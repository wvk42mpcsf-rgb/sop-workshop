# v1405 source pack 25

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0278-part-1

Path: `ServerStorage/KitRigs/Judas/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7dd362e9e882c21d6a9fd6f4e7ff1a136e80d65d8713b86a2d78431a7246e455`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Judas (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Judas blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): fall = the same clip with the arm keys lowered out of a flat T-pose (it T-posed on every jump/fall)
-- SOP anim fix (Tab, Oct 31 2026): fall = this avatar's own authored fall loop (was one frozen mid-jump frame; Web Shooter fell upside down)
-- Hot Potato kit Animate (Sloth v322-v326 SOP fixes: walk/run by sprint, item-hold variants, ledge-fall delay, landing squash,
-- turn shuffle, item torso/head fix) with this avatar's own uploaded animations (idle/walk/run/jump/fall/land + item variants).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP Judas (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://107606155323787", weight = 7 },
				{ id = "rbxassetid://107606155323787", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://74725545277705", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://88756143599211", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://136493071007351", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://81302206634739", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://73922806456753", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://105265655968187", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325: no yawn variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim
	-- SOP Judas idle fix (Nov 9 2026): his two idle entries are the same clip; picking the other copy restarted it mid-loop (a pop)
	if animName == "idle" and currentAnim == "idle" and currentAnimInstance ~= nil and currentAnimTrack ~= nil and currentAnimTrack.IsPlaying
		and currentAnimInstance.AnimationId == anim.AnimationId then anim = currentAnimInstance end

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (the owner's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 25.0, 23.34 -- SOP Judas (Oct 27): walks at 20 (sprint 27.5), so the speed fallback sits above the walk
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 23.38, 0.5, 1.5) -- SOP Judas: ~1.18x at the 27.5 sprint
	end
	return math.clamp(speed / 17.0, 0.45, 1.5) -- SOP Judas: ~1.18x at the 20 walk
end
-- SOP Judas idle fix (Tab, Nov 9 2026; the owner: "sometimes his idle is buggy and broken animation"): a tiny drift with no move input
-- (a bump, a wobbling pillar, the landing after his teleport) counted as walking (speed > 0.01), so he flickered between the idle and
-- a 0.45x walk-in-place, and every flick back restarted the idle from frame 0. Below this drift with no input he stays in his idle.
local SOP_IDLE_DRIFT = 1.5
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 and Humanoid.MoveDirection.Magnitude < 0.05 and speed < SOP_IDLE_DRIFT and not sopPred then speed = 0 end
	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- (SOP Hot Potato: the Sloth's Hibernate block that sat here is not part of this rig's Animate.)

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://79320120128763"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://94521784320486", run = "rbxassetid://121800133194137", idle = "rbxassetid://105422114705077" }
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````

## s0279-part-1

Path: `ServerStorage/KitRigs/Kangaroo/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `39258d7adf0fdf76e9c38af5a48bb5a77e108694b51122f35e69b9cfddea8d88`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- (Sloth leftover, always false on the Kangaroo)
local sopSuper = false -- SOP v334: true while the Kangaroo's Super Jump flip plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP v334: the Kangaroo's own animations (uploaded by the game owner). The rig has no idle/walk/run/jump/fall config objects,
	-- so these defaults are what plays. idle: boxer's bounce with the guard up; now and then a jab-jab-cross or a look-around + belly scratch.
	idle = 	{	
				{ id = "rbxassetid://81328743002482", weight = 6 },
				{ id = "rbxassetid://123220213066813", weight = 2 },
				{ id = "rbxassetid://104075555496215", weight = 2 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://74254623428197", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://70858618246228", weight = 10 } 
			}, 
	walktool = { -- items hold with the right shoulder only (v326), so the same hop plays while one is held
				{ id = "rbxassetid://74254623428197", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://70858618246228", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://131306680236153", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://106814579987266", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		-- SOP avatar fix (Nov 10): a play-once idle variant that re-rolled onto itself was skipped by playAnimation ("same animation"),
		-- so the finished track left the avatar frozen stiff until it moved. A finished track that does not loop always starts fresh.
		if currentAnimTrack ~= nil and not currentAnimTrack.Looped then currentAnimInstance = nil end
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325/v334: no idle variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v334 (Kangaroo custom animations, looks only): moving = hopping. Normal movement plays the hop ("walk", natural at the
-- Kangaroo's 18 studs/s), sprinting plays the big hop ("run", natural at 24.75 = 18 x 22/16). The run follows the sprint itself (the
-- player's "Sprinting" attribute, set by SprintServer) whenever he is moving (a phone thumbstick rarely gives full speed); a speed rule
-- stays as a fallback (speed boosts). Playback follows the real speed, so the hops keep pace with the ground.
local SOP_RUN_ON, SOP_RUN_OFF = 22.5, 21
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 24.75, 0.6, 1.45) -- 1.0x at 24.75 (the big hop's natural pace)
	end
	return math.clamp(speed / 18, 0.5, 1.45) -- 1.0x at 18 (the hop's natural pace)
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.25, Humanoid) -- SOP v334: settle into the boxer stance
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.08, Humanoid) -- SOP v334: snappy push-off
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- SOP v334: Kangaroo landings + the Super Jump flip (looks only; reads physics, never sets anything).
-- * After a real drop (> 0.35 s in the air): standing still = full-body squash into the crouch (tail slaps down, overshoot, settle);
--   moving = upper-body + tail squash only (Movement priority, the hop keeps the legs).
-- * Super Jump (KitAbilityHandler pushes the HumanoidRootPart up with a BodyVelocity of ~175): deep crouch, rocket stretch, a full
--   front flip on the way up, superhero spread at the top (Action4, so a held item can't half-cancel it); the fall loop takes over
--   when it ends, and the landing is the big squash.
do
	local IDS = { Land = "rbxassetid://110670498474180", LandMove = "rbxassetid://77350535921940", LandBig = "rbxassetid://77616377177055",
		SuperJump = "rbxassetid://133021819494887" }
	local PRI = { Land = Enum.AnimationPriority.Movement, LandMove = Enum.AnimationPriority.Movement,
		LandBig = Enum.AnimationPriority.Action4, SuperJump = Enum.AnimationPriority.Action4 }
	local LEN = { Land = 0.48, LandMove = 0.4, LandBig = 0.77, SuperJump = 1.35 }
	local tracks = {}
	local function track(k)
		if tracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = PRI[k] t.Looped = false tracks[k] = t else tracks[k] = false end
		end
		return tracks[k] or nil
	end
	local superSerial = 0
	local function playOnce(k, fadeIn, fadeOut)
		local t = track(k)
		if not t then return end
		t:Play(fadeIn)
		task.delay(math.max(0.05, LEN[k] - fadeOut), function() pcall(function() t:Stop(fadeOut) end) end)
	end
	local function endSuper(landed)
		if not sopSuper then return end
		sopSuper = false
		superSerial += 1
		local sj = tracks.SuperJump
		if sj then pcall(function() sj:Stop(if landed then 0.08 else 0.25) end) end
	end
	local function onSuper()
		if Humanoid.Health <= 0 then return end
		sopSuper = true
		sopAirSince = os.clock()
		superSerial += 1
		local my = superSerial
		local t = track("SuperJump")
		if t then t:Play(0.06) end
		task.delay(LEN.SuperJump - 0.2, function()
			if superSerial == my and t then pcall(function() t:Stop(0.3) end) end
		end)
		task.delay(6, function() if superSerial == my then sopSuper = false end end) -- never stuck "super" (lost landing)
	end
	local function watchRoot(hrp)
		hrp.ChildAdded:Connect(function(c)
			if c:IsA("BodyVelocity") then
				task.defer(function()
					local ok, v = pcall(function() return c.Velocity end)
					if ok and v and v.Y >= 120 and c.Parent == hrp then onSuper() end
				end)
			end
		end)
	end
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if hrp then watchRoot(hrp) end
	Humanoid.StateChanged:Connect(function(old, new)
		if new ~= Enum.HumanoidStateType.Landed then return end
		local air = os.clock() - sopAirSince
		if sopSuper then
			if air < 0.25 then return end -- the launch itself (still on the floor for a frame)
			endSuper(true)
			for _, k in { "Land", "LandMove" } do local t = tracks[k] if t then t:Stop(0.05) end end
			playOnce("LandBig", 0.05, 0.25)
		elseif air > 0.35 then
			if sopLastSpeed > 2 and pose == "Running" then playOnce("LandMove", 0.05, 0.15) else playOnce("Land", 0.05, 0.17) end
		end
	end)
	local function cleanup()
		superSerial += 1
		sopSuper = false
		for _, t in tracks do if t then pcall(function() t:Stop(0.1) end) end end
	end
	Humanoid.Died:Connect(cleanup)
	Figure.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://94590710334386", run = "rbxassetid://103795554058207", idle = "rbxassetid://134523559584975" } -- SOP v334: the hop's torso + head + tail
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and not sopSuper and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````

## s0280-part-1

Path: `ServerStorage/KitRigs/Keyboard Warrior/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `dc719d8c3db67fc6e495d474412551e51aa4edd40731a1c68d68264f16855388`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Keyboard Warrior (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Keyboard Warrior blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): fall = this avatar's own authored fall loop (was one frozen mid-jump frame; Web Shooter fell upside down)
-- Hot Potato kit Animate (Sloth v322-v326 SOP fixes: walk/run by sprint, item-hold variants, ledge-fall delay, landing squash,
-- turn shuffle, item torso/head fix) with this avatar's own uploaded animations (idle/walk/run/jump/fall/land + item variants).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP Keyboard Warrior (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://134743080233436", weight = 7 },
				{ id = "rbxassetid://134743080233436", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://70675070520442", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://112140492083273", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://130616376633011", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://83718137328920", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://97121303571674", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://110078191894553", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325: no yawn variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (the owner's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 23.75, 22.17 -- SOP Keyboard Warrior (Oct 27): walks at 19 (sprint 26.125), so the speed fallback sits above the walk
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 22.21, 0.5, 1.5) -- SOP Keyboard Warrior: ~1.18x at the 26.125 sprint
	end
	return math.clamp(speed / 16.15, 0.45, 1.5) -- SOP Keyboard Warrior: ~1.18x at the 19 walk
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- (SOP Hot Potato: the Sloth's Hibernate block that sat here is not part of this rig's Animate.)

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://71432434192884"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://81333986317311", run = "rbxassetid://118351803559454", idle = "rbxassetid://129788812242037" }
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````

## s0281-part-1

Path: `ServerStorage/KitRigs/Necromancer/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `86532a9478e8210ef6ded26ef45d4c13a7468cbb8c974d5aa148359ba94544b8`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Necromancer (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Necromancer blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): fall = the same clip with the arm keys lowered out of a flat T-pose (it T-posed on every jump/fall)
-- Hot Potato kit Animate (Sloth v322-v326 SOP fixes: walk/run by sprint, item-hold variants, ledge-fall delay, landing squash,
-- turn shuffle, item torso/head fix) with this avatar's own uploaded animations (idle/walk/run/jump/fall/land + item variants).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP Necromancer (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://136699703890190", weight = 7 },
				{ id = "rbxassetid://136699703890190", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://112608747265160", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://117965409999885", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://135016999921109", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://86667029547264", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://81670117549335", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://131303029565561", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325: no yawn variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (the owner's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 22.5, 21.01 -- SOP Necromancer (Oct 27): walks at 18 (sprint 24.75), so the speed fallback sits above the walk
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 21.04, 0.5, 1.5) -- SOP Necromancer: ~1.18x at the 24.75 sprint
	end
	return math.clamp(speed / 15.3, 0.45, 1.5) -- SOP Necromancer: ~1.18x at the 18 walk
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- (SOP Hot Potato: the Sloth's Hibernate block that sat here is not part of this rig's Animate.)

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://84812816537000"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://90867293581298", run = "rbxassetid://91980407290935", idle = "rbxassetid://121567711248621" }
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````

## s0282-part-1

Path: `ServerStorage/KitRigs/Phantom/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `de9d53557f48465c4f2a48150fa2c0082df9987e265f56997f74652cd5127d7a`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Phantom (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Phantom blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): fall = the same clip with the arm keys lowered out of a flat T-pose (it T-posed on every jump/fall)
-- Hot Potato kit Animate (Sloth v322-v326 SOP fixes: walk/run by sprint, item-hold variants, ledge-fall delay, landing squash,
-- turn shuffle, item torso/head fix) with this avatar's own uploaded animations (idle/walk/run/jump/fall/land + item variants).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP Phantom (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://86376765839208", weight = 7 },
				{ id = "rbxassetid://86376765839208", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://91151941633329", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://90644218700146", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://102768744254301", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://116908489916466", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://90865540940315", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://116550866230802", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325: no yawn variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (the owner's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 26.25, 24.51 -- SOP Phantom (Oct 27): walks at 21 (sprint 28.875), so the speed fallback sits above the walk
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 24.54, 0.5, 1.5) -- SOP Phantom: ~1.18x at the 28.875 sprint
	end
	return math.clamp(speed / 17.85, 0.45, 1.5) -- SOP Phantom: ~1.18x at the 21 walk
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- (SOP Hot Potato: the Sloth's Hibernate block that sat here is not part of this rig's Animate.)

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://78918521465323"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP Phantom (Oct 27 2026): the Phase reappear. The server hides her during Phase Walk and sets the character attribute "Phased";
-- when it clears she reappears with the second half of her signature move (sneak crouch, tiptoe, shush), Action4 so it wins over the
-- float. Looks only: reads the attribute, never sets anything. Cleaned up on death / removal.
do
	local SIG_ID = "rbxassetid://81922638531831"
	local REAPPEAR_AT = 1.1 -- s into the signature clip: the sneak crouch
	local sigTrack = nil
	local function getSig()
		if sigTrack == nil then
			local a = Instance.new("Animation")
			a.AnimationId = SIG_ID
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action4 t.Looped = false sigTrack = t else sigTrack = false end
		end
		return sigTrack or nil
	end
	task.defer(getSig) -- preload, so the reappear never waits on a download
	local wasPhased = Figure:GetAttribute("Phased") == true
	local conn = Figure:GetAttributeChangedSignal("Phased"):Connect(function()
		local p = Figure:GetAttribute("Phased") == true
		if not p and wasPhased and Humanoid.Health > 0 and Figure.Parent ~= nil then
			local t = getSig()
			if t then
				pcall(function()
					t:Play(0.08)
					t.TimePosition = REAPPEAR_AT
				end)
			end
		end
		wasPhased = p
	end)
	local function cleanup()
		if conn then conn:Disconnect() conn = nil end
		if sigTrack then pcall(function() sigTrack:Stop(0.1) end) end
	end
	Humanoid.Died:Connect(cleanup)
	Figure.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://116692672018068", run = "rbxassetid://83937399905025", idle = "rbxassetid://135045849039091" }
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````

## s0283-part-1

Path: `ServerStorage/KitRigs/Phoenix/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3c777d43f151ef9372ee9d67614b32647dace02a4ff66fcb9c061f9950ba7118`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Phoenix (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Phoenix blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): fall = this avatar's own authored fall loop (was one frozen mid-jump frame; Web Shooter fell upside down)
-- Hot Potato kit Animate (Sloth v322-v326 SOP fixes: walk/run by sprint, item-hold variants, ledge-fall delay, landing squash,
-- turn shuffle, item torso/head fix) with this avatar's own uploaded animations (idle/walk/run/jump/fall/land + item variants).
-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
-- SOP sprint fix (Tab, Oct 31 2026): walk <-> run (and their item variants) cross-fade in 0.12 s at the same stride phase,
-- follow the "Sprinting" attribute the moment it changes, and start on the key press (client prediction, 0.5 s) instead of
-- waiting for the server round trip + the 0.1 s poll. the owner, Oct 31: "the animation from walking to sprinting there is a
-- really bad and long transition". Before: the run always restarted at frame 0 with a 0.2 s blend, so at a random stride the
-- legs blended against each other (a stumble), and the switch waited for the attribute to replicate and the next poll.
local SOP_GAIT = { walk = true, run = true, walktool = true, runtool = true }
local SOP_GAIT_FADE = 0.12
local sopPred, sopPredUntil = false, 0
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP Phoenix (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://140327647078699", weight = 7 },
				{ id = "rbxassetid://140327647078699", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://93483865021705", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://99961725913446", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://74122501682667", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://139879798339741", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://124610128949323", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://136118425777767", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:Connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:Connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:Connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:Connect(scriptChildModified)
script.ChildRemoved:Connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, if repeatAnim == "idle" then 0.3 else 0.0, Humanoid) -- SOP v325: idle variant switches crossfade (no pop)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	if animName == "idle" and getTool() then idx = 1 end -- SOP v325: no yawn variant while holding an item (keeps the body layer on)
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		local sopPhase = nil -- SOP sprint fix: keep the stride phase between walk/run variants
		if currentAnimTrack ~= nil and SOP_GAIT[currentAnim] and SOP_GAIT[animName] then
			local okL, len = pcall(function() return currentAnimTrack.Length end)
			if okL and len and len > 0 then sopPhase = (currentAnimTrack.TimePosition / len) % 1 end
			if transitionTime > SOP_GAIT_FADE then transitionTime = SOP_GAIT_FADE end
		end
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		if sopPhase then -- SOP sprint fix
			local nt, ph = currentAnimTrack, sopPhase
			local function sync()
				local okL, len = pcall(function() return nt.Length end)
				if okL and len and len > 0 then pcall(function() nt.TimePosition = ph * len end) return true end
				return false
			end
			if not sync() then task.defer(function() if nt.IsPlaying then sync() end end) end
		end
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:Connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (the owner's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 25.0, 23.34 -- SOP Phoenix (Oct 27): walks at 20 (sprint 27.5), so the speed fallback sits above the walk
local function sopIsSprinting()
	if os.clock() < sopPredUntil then return sopPred end -- SOP sprint fix: the key press, until the server answers
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 23.38, 0.5, 1.5) -- SOP Phoenix: ~1.18x at the 27.5 sprint
	end
	return math.clamp(speed / 17.0, 0.45, 1.5) -- SOP Phoenix: ~1.18x at the 20 walk
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid) -- (walk <-> run variants use SOP_GAIT_FADE inside playAnimation)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (the owner: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		-- SOP v326: an SOP item (a Tool with an ItemId) is held by the game's shared item hold (right shoulder only). The stock
		-- "toolnone" pose (Idle priority, Torso keyed straight) would pin the Sloth's torso upright under it while he walks/runs.
		local heldTool = getTool()
		if heldTool and heldTool:GetAttribute("ItemId") ~= nil then
			if toolAnimTrack ~= nil then stopToolAnimations() end
			return
		end
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil, sopTurnHits = nil, 0, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		-- SOP v325: a turn has to last 2 ticks (0.2 s) before he shuffles, so aim flicks don't flip idle <-> walk
		if math.abs(d) / deltaTime > 2.2 then
			sopTurnHits += 1
			if sopTurnHits >= 2 then sopTurnUntil = time + 0.35 end
		else
			sopTurnHits = 0
		end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	-- SOP v325: no shuffle while an item is held (aiming turns him constantly; the idle <-> walk flip-flop was part of the item "trip out")
	if getTool() then
		if currentAnim == "walk" or currentAnim == "walktool" then playAnimation("idle", 0.3, Humanoid) end
		return
	end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:Connect(onDied)
Humanoid.Running:Connect(onRunning)
Humanoid.Jumping:Connect(onJumping)
Humanoid.Climbing:Connect(onClimbing)
Humanoid.GettingUp:Connect(onGettingUp)
Humanoid.FreeFalling:Connect(onFreeFall)
Humanoid.FallingDown:Connect(onFallingDown)
Humanoid.Seated:Connect(onSeated)
Humanoid.PlatformStanding:Connect(onPlatformStanding)
Humanoid.Swimming:Connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:Connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- (SOP Hot Potato: the Sloth's Hibernate block that sat here is not part of this rig's Animate.)

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://90863924160144"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP v325 (the owner, v324 playtest: "when I hold an item with the Sloth avatar it's so buggy kinda like the animations trip out"):
-- some items' hold anims (bows, sling, spear, sword/hammer, box) key the torso and head at rest (Action priority), which froze his
-- body. v324 answered with a 2x body copy blended 50/50 with them, which doubled his head bob with the sword/hammer/box (they don't
-- key the head), swelled whenever an item re-started its hold anim (weights mid-fade), and hard re-synced its clock every 0.1 s
-- (small snaps). Now: an exact 1x copy of the walk/run/idle's torso + head only (arms and legs masked) plays at Action2, so it
-- simply wins over the item's frozen torso/head, whatever the item's weights; it follows the main anim's speed and only re-syncs
-- on a real drift (>0.2 s). It steps aside at once for an item's own draw/swing/throw (Action2+) and comes back 0.3 s after.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle (also the Slam Hammer)
	}
	local BODY_IDS = { walk = "rbxassetid://118694408169489", run = "rbxassetid://106322436532065", idle = "rbxassetid://97920492154004" }
	local bodyTracks, own = {}, {}
	local freezers = {}
	local blockUntil = 0
	local active = nil
	local bodySpeed = 1
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function isItemAction(t)
		if own[t] then return false end
		local p = t.Priority
		return p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4
	end
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
			if not own[track] and not sopSleeping and sopWakeTrack == nil then
				task.defer(function() -- the item may set its priority right after Play
					if isItemAction(track) and track.IsPlaying then blockUntil = os.clock() + 0.3 stopBody(0.08) end
				end)
			end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action2 t.Looped = true bodyTracks[k] = t own[t] = true else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if isItemAction(t) and t.WeightCurrent > 0.05 then blockUntil = os.clock() + 0.3 return false end
			end
		end
		return os.clock() >= blockUntil
	end
	local function drift(a, b, len)
		local d = (a - b) % len
		return math.min(d, len - d)
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				pcall(function()
					local cur = currentAnimTrack
					if active ~= t then
						stopBody(0.15)
						t:Play(0.15)
						t:AdjustSpeed(currentAnimSpeed)
						bodySpeed = currentAnimSpeed
						if cur and cur.Length > 0 and t.Length > 0 then t.TimePosition = cur.TimePosition % t.Length end
						active = t
					else
						if math.abs(bodySpeed - currentAnimSpeed) > 0.01 then t:AdjustSpeed(currentAnimSpeed) bodySpeed = currentAnimSpeed end
						if cur and cur.Length > 0 and t.Length > 0 and drift(t.TimePosition, cur.TimePosition, t.Length) > 0.2 then
							t.TimePosition = cur.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end



-- v534 (GAME worker, Oct 28): TRUE PHOENIX form. When PhoenixServer swaps him into the bird after the egg (attribute PhoenixForm =
-- "bird"), this Animate switches to the bird's own clips (realistic flapping idle / walk / run, wing-spread glide as the fall).
do
	local BIRDSET = {
		idle = { { id = "rbxassetid://99865587551887", weight = 10 } },
		walk = { { id = "rbxassetid://131903006167194", weight = 10 } },
		run = { { id = "rbxassetid://139391091212875", weight = 10 } },
		walktool = { { id = "rbxassetid://71478413637467", weight = 10 } },
		runtool = { { id = "rbxassetid://103482862704653", weight = 10 } },
		jump = { { id = "rbxassetid://92129395322564", weight = 10 } },
		fall = { { id = "rbxassetid://100785907818306", weight = 10 } },
	}
	local function toBird()
		if Figure:GetAttribute("PhoenixForm") ~= "bird" then return end
		for name, list in pairs(BIRDSET) do
			animNames[name] = list
			pcall(configureAnimationSet, name, list)
		end
		local was = currentAnim
		pcall(stopAllAnimations)
		if was ~= nil and was ~= "" then pcall(playAnimation, was, 0.2, Humanoid) else pcall(playAnimation, "idle", 0.2, Humanoid) end
	end
	Figure:GetAttributeChangedSignal("PhoenixForm"):Connect(toBird)
	toBird()
end

-- SOP sprint fix (Tab, Oct 31 2026): react to the sprint state at once (not at the next 0.1 s poll), and predict it on the key press.
do
	local function sopRepick()
		if pose ~= "Running" then return end
		local sp = sopLastSpeed
		local md = Humanoid.MoveDirection.Magnitude
		if md > 0.05 then sp = math.max(sp, Humanoid.WalkSpeed * math.min(md, 1) / getRigScale()) end
		local nm = sopPickMove(sp)
		if nm ~= currentAnim then
			playAnimation(nm, SOP_GAIT_FADE, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sp))
		end
	end
	if sopPlayer then
		sopPlayer:GetAttributeChangedSignal("Sprinting"):Connect(function()
			sopPredUntil = 0 -- the server has answered
			pcall(sopRepick)
		end)
		if sopPlayer == game:GetService("Players").LocalPlayer then
			task.spawn(function()
				local api = nil
				for _ = 1, 60 do
					api = rawget(_G, "SOPSprint")
					if api then break end
					task.wait(0.25)
				end
				if not api or not api.Changed or Figure.Parent == nil then return end
				local conn
				conn = api.Changed:Connect(function(on)
					if Figure.Parent == nil then conn:Disconnect() return end
					local p = sopPlayer
					if p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") then return end
					if p:GetAttribute("SprintBlocked") or Figure:GetAttribute("SprintBlocked") then return end
					if on and (p:GetAttribute("SprintWinded") or (Humanoid:GetAttribute("SOP_SpeedMods") or 0) > 0) then return end
					if Humanoid.WalkSpeed <= 0.5 then return end
					sopPred = on == true
					sopPredUntil = os.clock() + 0.5
					pcall(sopRepick)
				end)
			end)
		end
	end
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = task.wait(0.1)
	move(time)
end


````
