-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerStorage.KitRigs.Swimmer.Animate (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOP Water Dash (Tab, Oct 23 2026): the water hold below steps aside while she dashes / hops (Figure attribute SwimmerDash). SOP v358 (Tab, Oct 20 2026): sudden-death rising water: height left to the server, only kept level/heading. SOP v357 (Tab, Oct 20 2026): underwater she stays level, faces where she swims and stays inside the swim band (no tumbling, no camera pops). SOP v340 (Tab, Oct 19 2026): water enter/leave hysteresis (no stand<->dive flicker at the surface). SOP v339: the SWIMMER's own Animate (from the v337 Phantom one): springy athletic idles, sporty walk/sprint, diver's jump,
-- SOP anim fix (Tab, Oct 31 2026): fall = the same clip with the arm keys lowered out of a flat T-pose (it T-posed on every jump/fall)
-- flutter-kick fall, landings + in the water (her blessing) a dive-in, a freestyle crawl that follows her real speed and treading water.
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
local sopSleeping = false -- (Sloth leftover, always false on the Swimmer)
local sopSuper = false -- (Kangaroo leftover, always false on the Swimmer)
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)
local sopSwimming = false -- SOP v339: true while the Swimmer is in the water (her swim anims own the body then)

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
	-- SOP v339: the Swimmer's own animations (uploaded by the game owner). The rig has no idle/walk/run/jump/fall config objects,
	-- so these defaults are what plays. idle: a springy athletic ready stance on her toes; now and then she tugs her goggles down and
	-- snaps them back up, or does the pre-race arm swings + shake-out. walk: a bouncy sporty stride; run (sprint): a full athletic sprint.
	idle = 	{	
				{ id = "rbxassetid://106114393286289", weight = 6 },
				{ id = "rbxassetid://91285065324268", weight = 2 },
				{ id = "rbxassetid://73039032002579", weight = 2 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://120048909096794", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://77061311638047", weight = 10 } 
			}, 
	walktool = { -- items hold with the right shoulder only (v326), so the same float plays while one is held
				{ id = "rbxassetid://120048909096794", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://77061311638047", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://123921079370188", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://99326841939570", weight = 10 } 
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
		table.insert(animTable[name].connections, config.ChildAdded:connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:connect(function(property) configureAnimationSet(name, fileList) end))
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

script.ChildAdded:connect(scriptChildModified)
script.ChildRemoved:connect(scriptChildModified)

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
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)
		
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

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:connect(toolKeyFrameReachedFunc)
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


-- SOP v339 (Swimmer custom animations, looks only): normal movement plays her bouncy stride ("walk", natural at the Swimmer's 19 studs/s),
-- sprinting plays the athletic sprint ("run", natural at 26.125 = 19 x 22/16). The run follows the sprint itself (the player's "Sprinting"
-- attribute, set by SprintServer) whenever she is moving (a phone thumbstick rarely gives full speed); a speed rule stays as a fallback
-- (speed boosts). Playback follows the real speed, so her feet keep pace with her.
local SOP_RUN_ON, SOP_RUN_OFF = 23.75, 22.2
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
		return math.clamp(speed / 26.125, 0.6, 1.45) -- 1.0x at 26.125 (the sprint's natural pace)
	end
	return math.clamp(speed / 19, 0.5, 1.45) -- 1.0x at 19 (the stride's natural pace)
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
			playAnimation("idle", 0.25, Humanoid) -- SOP v339: settle into her ready stance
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
	playAnimation("jump", 0.08, Humanoid) -- SOP v339: wind-up, then a diver's take-off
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
Humanoid.Died:connect(onDied)
Humanoid.Running:connect(onRunning)
Humanoid.Jumping:connect(onJumping)
Humanoid.Climbing:connect(onClimbing)
Humanoid.GettingUp:connect(onGettingUp)
Humanoid.FreeFalling:connect(onFreeFall)
Humanoid.FallingDown:connect(onFallingDown)
Humanoid.Seated:connect(onSeated)
Humanoid.PlatformStanding:connect(onPlatformStanding)
Humanoid.Swimming:connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:connect(function(msg)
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
-- SOP v339: Swimmer landings + the water (looks only; reads physics/attributes, never sets anything).
-- * After a real drop (> 0.35 s in the air): standing still = legs split to absorb, lean in, spring back up and settle; moving = upper
--   body only (Movement priority, the stride keeps the legs).
-- * The water (her blessing: WaterDeath keeps her alive while her water meter lasts, pins her in the shallow band under the surface and
--   gives her the 3x swim boost): the moment her root drops into the water (the same line WaterDeath uses: WATER_Y -1 + margin 2) she
--   dives in (streamline + dolphin kick), then swims a freestyle crawl whose playback follows her real speed (1.0x at 57 = 19 x 3) or,
--   when she is barely moving, treads water. It all stops the moment she leaves the water, dies, or starts drowning (the player
--   attribute "Drowning", set by WaterDeath when the meter runs out: its own drowning animation then plays as before).
do
	local IDS = { Land = "rbxassetid://102098765858743", LandMove = "rbxassetid://107860222767532", Dive = "rbxassetid://134963014648914",
		Swim = "rbxassetid://106140520974646", SwimIdle = "rbxassetid://134318158212456" }
	local PRI = { Land = Enum.AnimationPriority.Movement, LandMove = Enum.AnimationPriority.Movement, Dive = Enum.AnimationPriority.Movement,
		Swim = Enum.AnimationPriority.Movement, SwimIdle = Enum.AnimationPriority.Movement }
	local LOOP = { Swim = true, SwimIdle = true }
	local LEN = { Land = 0.55, LandMove = 0.4, Dive = 0.55 }
	local WATER_LINE = -1 + 2 -- WaterDeath: WATER_Y = -1, WATER_MARGIN = 2 (in the water below this height)
	local SWIM_PACE = 57 -- her 19 studs/s x the water's 3x boost
	local tracks = {}
	local function track(k)
		if tracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = PRI[k] t.Looped = LOOP[k] == true tracks[k] = t else tracks[k] = false end
		end
		return tracks[k] or nil
	end
	local function playOnce(k, fadeIn, fadeOut)
		local t = track(k)
		if not t then return end
		t:Play(fadeIn)
		task.delay(math.max(0.05, LEN[k] - fadeOut), function() pcall(function() t:Stop(fadeOut) end) end)
	end
	local swimming, swimSince, leftWaterAt, swimKey = false, 0, -10, nil
	-- SOP v340 (real client s28: on a submerged pillar right at the surface she flipped stand <-> dive about once a second): hysteresis.
	-- Into the water only after the root has stayed below the line for ENTER_HOLD s; out only after it has stayed EXIT_RISE studs above
	-- the line for EXIT_HOLD s (drowning / death still stop her at once); the dive-in plays at most once per DIVE_GAP s (a quick
	-- re-entry goes straight to the crawl / treading). Reads only; nothing in the game's water scripts changes.
	local ENTER_HOLD, EXIT_RISE, EXIT_HOLD, DIVE_GAP = 0.25, 0.6, 0.4, 1.5
	local belowSince, aboveSince, lastDiveAt = nil, nil, -10
	local root = Figure:WaitForChild("HumanoidRootPart", 10)
	local function drowning() return sopPlayer ~= nil and sopPlayer:GetAttribute("Drowning") == true end
	local function stopSwim(fade)
		for _, k in { "Dive", "Swim", "SwimIdle" } do local t = tracks[k] if t and t.IsPlaying then pcall(function() t:Stop(fade) end) end end
		swimKey = nil
	end
	task.defer(function() track("Dive") track("Swim") track("SwimIdle") end) -- preload, so the dive never waits on a download
	Humanoid.StateChanged:Connect(function(old, new)
		if new ~= Enum.HumanoidStateType.Landed then return end
		if swimming or os.clock() - leftWaterAt < 0.6 then return end
		local air = os.clock() - sopAirSince
		if air > 0.35 then
			if sopLastSpeed > 2 and pose == "Running" then playOnce("LandMove", 0.05, 0.15) else playOnce("Land", 0.05, 0.2) end
		end
	end)
	task.spawn(function()
		while root and Figure.Parent ~= nil and Humanoid.Health > 0 do
			local now, y, dr = os.clock(), root.Position.Y, drowning()
			if not swimming then
				aboveSince = nil
				if y < WATER_LINE and not dr then
					belowSince = belowSince or now
					if now - belowSince >= ENTER_HOLD then
						swimming = true
						sopSwimming = true
						belowSince = nil
						for _, k in { "Land", "LandMove" } do local t = tracks[k] if t then t:Stop(0.05) end end
						if now - lastDiveAt >= DIVE_GAP then
							lastDiveAt = now
							swimSince = now
							local d = track("Dive")
							if d then d:Play(0.08) end
						else
							swimSince = now - 0.4 -- re-entry inside DIVE_GAP: no second dive, straight to the crawl / treading
						end
					end
				else
					belowSince = nil
				end
			else
				belowSince = nil
				local leave = dr
				if not leave then
					if y > WATER_LINE + EXIT_RISE then
						aboveSince = aboveSince or now
						leave = now - aboveSince >= EXIT_HOLD
					else
						aboveSince = nil
					end
				end
				if leave then
					swimming = false
					sopSwimming = false
					aboveSince = nil
					leftWaterAt = now
					stopSwim(0.2)
				end
			end
			if swimming and os.clock() - swimSince > 0.4 then
				local v = root.AssemblyLinearVelocity
				local sp = Vector3.new(v.X, 0, v.Z).Magnitude
				local want = if sp > 6 then "Swim" elseif sp < 3.5 then "SwimIdle" else (swimKey or "SwimIdle")
				if want ~= swimKey then
					local old = swimKey and tracks[swimKey]
					local t = track(want)
					if t then t:Play(0.25) end
					if old then pcall(function() old:Stop(0.25) end) end
					local dv = tracks.Dive
					if dv and dv.IsPlaying then pcall(function() dv:Stop(0.25) end) end
					swimKey = want
				end
				local t = swimKey and tracks[swimKey]
				if t then
					t:AdjustSpeed(if swimKey == "Swim" then math.clamp(sp / SWIM_PACE, 0.4, 1.6) else 1)
				end
			end
			task.wait(0.1)
		end
		stopSwim(0.1)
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
	local BODY_IDS = { walk = "rbxassetid://138743459539166", run = "rbxassetid://130155342820512", idle = "rbxassetid://107145144492039" } -- SOP v339: the stride's / stance's torso + head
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
			if not sopSleeping and not sopSuper and not sopSwimming and sopWakeTrack == nil and pose ~= "FreeFall" and freezing() then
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

-- SOP v357/v358 (the owner, 9:40 PM Oct 19 recording: "Swimmer's underwater animation when she was swimming was bugged"): underwater she
-- tumbled - lying sideways, head-down, spinning between frames - and the camera kept popping above and below the surface. Cause: the
-- sea is terrain water, so the Humanoid is in Roblox's Swimming state (buoyancy lifts her, the state tilts her body) while WaterDeath
-- (server, untouched) holds her in its band 2.5-5.5 studs under the line every 0.1 s with root.CFrame = CFrame.new(x, y, z): each tick
-- she floated past the top of the band, was snapped back down AND her rotation was wiped to upright-facing-north, then the swim state
-- turned her again - plus her crawl already lays the body flat (root lean 80), so any extra tilt put her head-down. The camera rode
-- that sawtooth across the surface. Now, on her own client only, while she is in the water with meter left (in the round, not
-- drowning): her root stays inside WaterDeath's own band (so the server never has to snap her), stays level, and faces the way she
-- swims with a smooth turn (keeps her heading when she stops). The anims give the pose: flat freestyle crawl moving, upright treading
-- still. Same band, same speed, the meter drains exactly as before; drowning, death, the lobby and dry land are untouched.
-- v358: during SUDDEN DEATH (the rising water; RoundSystem moves the KillPlane up from -15 and lifts a Swimmer with meter to the risen
-- surface + 2 while her meter drains) her height is left entirely to the server (so the meter drains exactly as before); she is only
-- kept level and facing her swim direction there, so she no longer spins.
do
	local RunService = game:GetService("RunService")
	local WATER_Y, WATER_MARGIN, FLOAT_BAND = -1, 2, 5.5 -- WaterDeath's numbers (in the water below WATER_Y + WATER_MARGIN)
	local TOP_Y, BOT_Y = WATER_Y - 2.5, WATER_Y - FLOAT_BAND -- WaterDeath's swim band for a Swimmer with meter
	local EDGE = 0.15 -- stay this far inside the band, so WaterDeath's own check never fires
	local TURN = 9 -- heading follows her move direction (per second, smooth)
	local RISE_KP = 0 -- KillPlane above this = the sudden-death rise is on (RoundSystem: -15 normally; the risen line + 1 (>= 1) during/after the rise)
	local root = Figure:WaitForChild("HumanoidRootPart", 10)
	local me = sopPlayer or game:GetService("Players").LocalPlayer
	local heading = nil
	local kp, nextLook = nil, 0
	local function killPlaneY()
		local now = os.clock()
		if (kp == nil or kp.Parent == nil) and now >= nextLook then
			nextLook = now + 2
			local arena = workspace:FindFirstChild("Arena")
			local wc = arena and arena:FindFirstChild("WaterController")
			kp = wc and wc:FindFirstChild("KillPlane")
		end
		if kp and kp.Parent then return kp.Position.Y end
		return nil
	end
	local function mode()
		if root == nil or root.Parent == nil or Humanoid.Health <= 0 or me == nil then return nil end
		if root.Anchored or Humanoid.Sit or Humanoid.PlatformStand then return nil end
		if Figure:GetAttribute("SwimmerDash") ~= nil then return nil end -- SOP Water Dash: SwimmerDashServer flies her (dash / hop); don't hold her in the band
		if me:GetAttribute("InRound") ~= true or me:GetAttribute("Drowning") == true then return nil end
		local m = me:GetAttribute("WaterMeter")
		if type(m) ~= "number" or m <= 0 then return nil end
		local y = root.Position.Y
		local ky = killPlaneY()
		if ky and ky > RISE_KP then
			if y < ky + 2 then return "level" end -- in the risen water or popped up to RoundSystem's lift height (line + 2): it owns her height
			return nil
		end
		if y < WATER_Y + WATER_MARGIN then return "band" end
		return nil
	end
	local function yawOf(x, z) return math.atan2(-x, -z) end
	local function hold(dt)
		local md_ = mode()
		if md_ == nil then heading = nil return end
		local cf = root.CFrame
		local pos = cf.Position
		local md = Humanoid.MoveDirection
		local mx, mz = md.X, md.Z
		local moving = mx * mx + mz * mz > 0.01
		if heading == nil then
			if moving then heading = yawOf(mx, mz)
			else
				local lv = cf.LookVector
				heading = if lv.X * lv.X + lv.Z * lv.Z > 0.01 then yawOf(lv.X, lv.Z) else 0
			end
		elseif moving then
			local d = (yawOf(mx, mz) - heading + math.pi) % (2 * math.pi) - math.pi
			heading += d * math.min(1, dt * TURN)
		end
		local y = pos.Y
		if md_ == "band" then
			y = math.clamp(pos.Y, BOT_Y + EDGE, TOP_Y - EDGE)
			local v = root.AssemblyLinearVelocity
			local vy = v.Y
			if (y >= TOP_Y - EDGE and vy > 0) or (y <= BOT_Y + EDGE and vy < 0) then vy = 0 end
			if vy ~= v.Y then root.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z) end
		end
		root.CFrame = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, heading, 0)
		root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
	end
	local conn = RunService.PostSimulation:Connect(function(dt) pcall(hold, dt) end)
	local function stop() if conn then conn:Disconnect() conn = nil end end
	Humanoid.Died:Connect(stop)
	Figure.AncestryChanged:Connect(function(_, parent) if parent == nil then stop() end end)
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
	local _, time = wait(0.1)
	move(time)
end


