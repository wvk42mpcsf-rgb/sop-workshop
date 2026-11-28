# v1388 source pack 24

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0272-part-1

Path: `ServerStorage/KitRigs/Berserker/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e78f974b5d8c524cfbf6dc7f2c7ae7b5aee9b38fa1714e2279ff3cce30af41d3`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Berserker (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Berserker blessing avatar's own Animate, built from the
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
	-- SOP Berserker (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://107582098183895", weight = 7 },
				{ id = "rbxassetid://107582098183895", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://102456405196900", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://100634312216777", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://103924457846088", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://108624446738328", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://125204900627226", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://105738966191161", weight = 10 } 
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
local SOP_RUN_ON, SOP_RUN_OFF = 23.75, 22.17 -- SOP Berserker (Oct 27): walks at 19 (sprint 26.125), so the speed fallback sits above the walk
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
		return math.clamp(speed / 22.21, 0.5, 1.5) -- SOP Berserker: ~1.18x at the 26.125 sprint
	end
	return math.clamp(speed / 16.15, 0.45, 1.5) -- SOP Berserker: ~1.18x at the 19 walk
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
	landAnim.AnimationId = "rbxassetid://77012285749876"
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
	local BODY_IDS = { walk = "rbxassetid://95842585384932", run = "rbxassetid://104623790515567", idle = "rbxassetid://120683571781202" }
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

## s0273-part-1

Path: `ServerStorage/KitRigs/Builderman/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2e530f5952e71b001f97119bc5078dcbaf9b5a8689a59602b8cb8f593987f3e0`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Builderman (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Builderman blessing avatar's own Animate, built from the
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
	-- SOP Builderman (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://97166971044799", weight = 7 },
				{ id = "rbxassetid://97166971044799", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://103851861480750", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://114908917316406", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://138992192643700", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://103005646524993", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://81909492805961", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://119155676006895", weight = 10 } 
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
local SOP_RUN_ON, SOP_RUN_OFF = 21.25, 19.84 -- SOP Builderman (Oct 27): walks at 17 (sprint 23.375), so the speed fallback sits above the walk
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
		return math.clamp(speed / 19.87, 0.5, 1.5) -- SOP Builderman: ~1.18x at the 23.375 sprint
	end
	return math.clamp(speed / 14.45, 0.45, 1.5) -- SOP Builderman: ~1.18x at the 17 walk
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
	landAnim.AnimationId = "rbxassetid://133971724358943"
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
	local BODY_IDS = { walk = "rbxassetid://125487590364087", run = "rbxassetid://138433302253080", idle = "rbxassetid://108709197639474" }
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

## s0274-part-1

Path: `ServerStorage/KitRigs/Chronos/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b3a8b94da9bbb76c8437cdce2f3751a7b53ede69367b0e72f7bc1f5fa8eb20d0`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Chronos (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Chronos blessing avatar's own Animate, built from the
-- SOP anim fix (Tab, Oct 31 2026): jump, fall = the same clip with the arm keys lowered out of a flat T-pose (it T-posed on every jump/fall)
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
	-- SOP Chronos (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://80462234403697", weight = 7 },
				{ id = "rbxassetid://80462234403697", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://80328541276209", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://126879119172823", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://72300876793294", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://84560742788920", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://101759336172155", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://96291110249273", weight = 10 } 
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
local SOP_RUN_ON, SOP_RUN_OFF = 27.5, 25.67 -- SOP Chronos (Oct 27): walks at 22 (sprint 30.25), so the speed fallback sits above the walk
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
		return math.clamp(speed / 25.71, 0.5, 1.5) -- SOP Chronos: ~1.18x at the 30.25 sprint
	end
	return math.clamp(speed / 18.7, 0.45, 1.5) -- SOP Chronos: ~1.18x at the 22 walk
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
	landAnim.AnimationId = "rbxassetid://98994449731553"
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

-- SOP Chronos (Oct 27 2026): the Temporal Stasis cast. TemporalStasisServer sets the character attribute "StasisCast" for his 1.5 s
-- cast; he plays his signature move: palm thrust (0.5 s), the freeze hold (0.8-1.6 s, the dial lands inside it), then the sweeping
-- release. Action4 so it wins over walk/idle. A cancelled cast (StasisCast cleared before the freeze) stops it. Looks only.
do
	local SIG_ID = "rbxassetid://78602990634813"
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
	task.defer(getSig)
	local was = Figure:GetAttribute("StasisCast") ~= nil
	local conn = Figure:GetAttributeChangedSignal("StasisCast"):Connect(function()
		local on = Figure:GetAttribute("StasisCast") ~= nil
		local t = getSig()
		if on and not was and Humanoid.Health > 0 and t then
			pcall(function() t:Play(0.08) end)
		elseif not on and was and t and t.IsPlaying and t.TimePosition < 0.75 then
			pcall(function() t:Stop(0.15) end) -- cancelled before the freeze
		end
		was = on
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
	local BODY_IDS = { walk = "rbxassetid://82134187549291", run = "rbxassetid://84407487815382", idle = "rbxassetid://79231830923617" }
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

## s0275-part-1

Path: `ServerStorage/KitRigs/Flash/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `afcd2929794a42f93e7fb393c1b97acd724acecd27ec575afce2c39996ccc190`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Flash (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Flash blessing avatar's own Animate, built from the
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
	-- SOP Flash (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://95923169065176", weight = 7 },
				{ id = "rbxassetid://95923169065176", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://129272434426170", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://93748331014676", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://135408383102845", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://108878847940660", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://113837285942811", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://116098108085886", weight = 10 } 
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
local SOP_RUN_ON, SOP_RUN_OFF = 31.25, 29.18 -- SOP Flash (Oct 27): walks at 25 (sprint 34.375), so the speed fallback sits above the walk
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
		return math.clamp(speed / 29.22, 0.5, 1.5) -- SOP Flash: ~1.18x at the 34.375 sprint
	end
	return math.clamp(speed / 21.25, 0.45, 1.5) -- SOP Flash: ~1.18x at the 25 walk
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
	landAnim.AnimationId = "rbxassetid://124688636585053"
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
	local BODY_IDS = { walk = "rbxassetid://97502002270126", run = "rbxassetid://128186216996881", idle = "rbxassetid://118065513209423" }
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

## s0276-part-1

Path: `ServerStorage/KitRigs/Hot Potato/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3d0f1a37237e2d496cea61349ee1d68960f4761d260c555c1967b83e86ff5896`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP Hot Potato (Tab, Oct 27 2026, step 4 of the overnight avatar run): the Hot Potato blessing avatar's own Animate, built from the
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
	-- SOP Hot Potato (Oct 27 2026): this avatar's own animations (anims.json from the step-3 animation pass). The rig has no
	-- idle/walk/run/jump/fall config objects, so these defaults are what plays.
	idle = 	{	
				{ id = "rbxassetid://113798556422626", weight = 7 },
				{ id = "rbxassetid://113798556422626", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://128888614659968", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://131819557521587", weight = 10 } 
			}, 
	walktool = { -- same walk/run with the right arm left to the item's hold anim
				{ id = "rbxassetid://95116700609412", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://81641229177165", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://98430203448143", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://83281580430387", weight = 10 } 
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
local SOP_RUN_ON, SOP_RUN_OFF = 21.25, 19.84 -- SOP Hot Potato (Oct 27): walks at 17 (sprint 23.375), so the speed fallback sits above the walk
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
		return math.clamp(speed / 19.87, 0.5, 1.5) -- SOP Hot Potato: ~1.18x at the 23.375 sprint
	end
	return math.clamp(speed / 14.45, 0.45, 1.5) -- SOP Hot Potato: ~1.18x at the 17 walk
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
	landAnim.AnimationId = "rbxassetid://119119661866214"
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
	local BODY_IDS = { walk = "rbxassetid://104286381393149", run = "rbxassetid://78372519941607", idle = "rbxassetid://126121719381334" }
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

## s0277-part-1

Path: `ServerStorage/KitRigs/Infinity/Animate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `70e3f64e45ef3d9bfebeba06aaf48e2be9fbce226948eae6d3e5d53173eb46c4`.

````lua
-- batch 85 (code-quality lane): :connect -> :Connect; wait(0.1) -> task.wait(0.1). Deprecated-alias modernization only; behaviour-identical. Humanoid:LoadAnimation left untouched -- needs a client check (see batch85-report.md).
-- SOP v389 (Tab, Oct 21 2026): INFINITY - the v385 Animate with the HOLLOW SINGULARITY charge / release in place of the Void Pull.
-- SOP v385 (Tab, Oct 21 2026): INFINITY's Animate - the kit Animate (v337/v382 lineage) with his own animations: power-stance idle
-- (+ conjures an orb, + power check), armoured stride, superhero dash, launch, fall, superhero landing, and the Void Pull.
-- SOP v382 (Tab, Oct 21 2026): Phantom TDS rebuild - same Animate logic, her new animation set (idle/look-back/spectral twirl, glide walk,
-- phantom dash, jump, fall, landings, Phase reappear) on the R6 joints + the Cape and Hair motors.
-- SOP v337 (Tab, Oct 19 2026): the PHANTOM's own Animate (from the v336 Seraph one): ghostly hover idle/glide walk/dash sprint/jump/fall/landings + the Phase reappear.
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
local sopSleeping = false -- (Sloth leftover, always false on the Phantom)
local sopSuper = false -- (Kangaroo leftover, always false on the Phantom)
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
	-- SOP v337: the Phantom's own animations (uploaded by the game owner). The rig has no idle/walk/run/jump/fall config objects,
	-- so these defaults are what plays. idle: she hovers a hand above the floor, slow ghostly bob, the cloak breathing late; now and
	-- then an eerie look over her shoulder or a slow ghost spin with the cloak fanning out. walk: a hovering glide; run (sprint): a
	-- low phantom dash with the arms swept back and the cloak streaming.
	idle = 	{	
				{ id = "rbxassetid://118083339176491", weight = 6 },
				{ id = "rbxassetid://134241357210847", weight = 2 },
				{ id = "rbxassetid://102645929167970", weight = 2 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://99773431695934", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://136467642664174", weight = 10 } 
			}, 
	walktool = { -- items hold with the right shoulder only (v326), so the same float plays while one is held
				{ id = "rbxassetid://99773431695934", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://136467642664174", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://104976207080306", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://86768305952822", weight = 10 } 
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


-- SOP v337 (Phantom custom animations, looks only): moving = gliding. Normal movement plays the hover glide ("walk", natural at the
-- Phantom's 21 studs/s), sprinting plays the phantom dash ("run", natural at 28.875 = 21 x 22/16). The run follows the sprint itself (the
-- player's "Sprinting" attribute, set by SprintServer) whenever she is moving (a phone thumbstick rarely gives full speed); a speed rule
-- stays as a fallback (speed boosts). Playback follows the real speed, so the glide and the cloak keep pace with her.
local SOP_RUN_ON, SOP_RUN_OFF = 26.25, 24.5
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
		return math.clamp(speed / 24.75, 0.6, 1.45) -- 1.0x at 24.75 (his dash's natural pace, 18 x 22/16)
	end
	return math.clamp(speed / 18, 0.5, 1.45) -- 1.0x at 18 (his stride's natural pace)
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
			playAnimation("idle", 0.3, Humanoid) -- SOP v337: drift softly into the hover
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
	playAnimation("jump", 0.08, Humanoid) -- SOP v337: dip, then float up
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
-- SOP v337: Phantom landings + the Phase reappear (looks only; reads physics/attributes, never sets anything).
-- * After a real drop (> 0.35 s in the air): standing still = soft ghostly touchdown (small dip, the cloak drops and swishes with an
--   overshoot); moving = upper body + cloak only (Movement priority, the glide keeps the legs).
-- * Phase (Q): the server hides her for 3 s and sets the character attribute "Phased". When it clears she reappears curled up in the
--   cloak and unfurls (arms thrown open, cloak flaring, a little rise, settle) - Action4, ~1.2 s. Nothing plays while she is hidden.
do
	local IDS = { Land = "rbxassetid://97981623946395", LandMove = "rbxassetid://85752536712716", ChargeHold = "rbxassetid://100404497934003", ChargeMerge = "rbxassetid://117008588102295", Release = "rbxassetid://94400819851815", ReleaseFull = "rbxassetid://94048390016101" }
	local PRI = { Land = Enum.AnimationPriority.Movement, LandMove = Enum.AnimationPriority.Movement, ChargeHold = Enum.AnimationPriority.Action4, ChargeMerge = Enum.AnimationPriority.Action4, Release = Enum.AnimationPriority.Action4, ReleaseFull = Enum.AnimationPriority.Action4 }
	local LEN = { Land = 0.6, LandMove = 0.42, ChargeHold = 1.6, ChargeMerge = 0.8, Release = 0.6, ReleaseFull = 0.7 }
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
	local function playOnce(k, fadeIn, fadeOut)
		local t = track(k)
		if not t then return end
		t:Play(fadeIn)
		task.delay(math.max(0.05, LEN[k] - fadeOut), function() pcall(function() t:Stop(fadeOut) end) end)
	end
	task.defer(function() track("ChargeHold") track("ChargeMerge") track("Release") track("ReleaseFull") end) -- preload, so the charge never waits on a download
	-- SOP v389 INFINITY "HOLLOW SINGULARITY" (the owner's spec, Oct 21 2026; replaces the Void Pull): the server
	-- (ServerScriptService.InfinitySingularityServer) sets character attributes and this plays the poses. Looks only, sets nothing.
	--   SingularityCharge = the server clock when his charge began (nil when it ends): "ChargeHold" (torso arched back, arms out
	--   holding the crimson + azure orbs, legs dangling as he hovers), then from 2.5 s (v389b: 4 s charge) a 0.4 s crossfade into
	--   "ChargeMerge" (arms spread wide and forward, palms out, around the big purple orb), held still until the 4 s POP, then a
	--   straining tremble at full charge (v389c), held until the charge ends.
	--   SingularityFire = changes on every shot: "Release" (a snappy dual-palm thrust), or "ReleaseFull" (the same + recoil kick)
	--   when SingularityFireCharge > 0.5.
	local chargeT0 = nil
	local function setLoop(k) local t = track(k) if t then t.Looped = true end return t end
	local function stopCharge(fade)
		chargeT0 = nil
		for _, k in { "ChargeHold", "ChargeMerge" } do local t = tracks[k] if t and t.IsPlaying then t:Stop(fade or 0.12) end end
	end
	Figure:GetAttributeChangedSignal("SingularityCharge"):Connect(function()
		local t0 = Figure:GetAttribute("SingularityCharge")
		if type(t0) == "number" and Humanoid.Health > 0 then
			chargeT0 = t0
			for _, k in { "Land", "LandMove", "Release", "ReleaseFull" } do local t = tracks[k] if t then t:Stop(0.05) end end
			local m = tracks.ChargeMerge if m and m.IsPlaying then m:Stop(0.05) end
			local h = setLoop("ChargeHold")
			if h then h:Play(0.12) end
		else
			stopCharge(0.1)
		end
	end)
	game:GetService("RunService").Heartbeat:Connect(function()
		if not chargeT0 then return end
		local held = workspace:GetServerTimeNow() - chargeT0
		if held >= 2.5 then
			local m = tracks.ChargeMerge
			if not (m and m.IsPlaying) then
				m = setLoop("ChargeMerge")
				if m then m:Play(0.4) end
				local h = tracks.ChargeHold
				if h then h:Stop(0.4) end
			end
			-- v389c (the owner's spec: his arms jitter at MAX charge only): the merge pose is held still (speed 0 = its first frame,
			-- the steady pose) while the orbs pull in (2.5-4.0 s), and its straining tremble loop only runs once he is at full
			-- charge (4.0 s, the POP). Looks only.
			if m then
				local want = (held >= 4.0) and 1 or 0
				if m.Speed ~= want then m:AdjustSpeed(want) end
			end
		end
	end)
	Figure:GetAttributeChangedSignal("SingularityFire"):Connect(function()
		if not Figure:GetAttribute("SingularityFire") or Humanoid.Health <= 0 then return end
		stopCharge(0.05)
		-- v389b: a full-charge shot gets the recoil pose (0.5-stud backward kick of the torso, arms bucking up)
		playOnce((tonumber(Figure:GetAttribute("SingularityFireCharge")) or 0) > 0.5 and "ReleaseFull" or "Release", 0.03, 0.18)
	end)
	Humanoid.StateChanged:Connect(function(old, new)
		if new ~= Enum.HumanoidStateType.Landed then return end
		local ph = tracks.Release
		if ph and ph.IsPlaying then return end
		local air = os.clock() - sopAirSince
		if air > 0.35 then
			if sopLastSpeed > 2 and pose == "Running" then playOnce("LandMove", 0.05, 0.15) else playOnce("Land", 0.05, 0.2) end
		end
	end)
	local function cleanup()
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
	local BODY_IDS = { walk = "rbxassetid://71393021952513", run = "rbxassetid://134392591128194", idle = "rbxassetid://90640577439963" } -- SOP v337: the glide's torso + head + cloak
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
