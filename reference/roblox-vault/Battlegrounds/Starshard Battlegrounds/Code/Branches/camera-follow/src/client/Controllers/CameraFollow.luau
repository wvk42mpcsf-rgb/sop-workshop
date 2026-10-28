--!strict
-- R205: the one owner of CameraType and CameraSubject (rules and the root cause in Shared/Logic/CameraFollowLogic).
-- With no holder the camera is Custom on the local character's current Humanoid; a holder (the picker showcase)
-- gets a Scriptable camera whose subject still tracks the newest Humanoid, so releasing it always follows the live
-- avatar. Re-checked on every new character, a late Humanoid, a replaced camera, and any outside change to the type
-- or subject. R206: the decisions live in CameraFollowLogic.core (spec-driven); this file only wires Roblox to it.
-- Never writes FieldOfView or CFrame shake (SurgeCamera / Feel own those; a holder's frame callback stages its own
-- showcase). Client-only, visual only.
--
--   CameraFollow.start()                  hooks (idempotent; hold/release also start it)
--   CameraFollow.hold(reason, frame?)     e.g. "picker": Scriptable until released; frame(camera, replaced) stages
--                                         the held camera now and again on any replaced CurrentCamera
--   CameraFollow.release(reason)          back to Custom on the current Humanoid
--   CameraFollow.status()                 { held, cameraType, hasHumanoid, following } for Studio checks
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logic = require(ReplicatedStorage.Shared.Logic.CameraFollowLogic)

local CameraFollow = {}

local player = Players.LocalPlayer
local started = false
local watched: Camera? = nil
local watchers: { RBXScriptConnection } = {}
local characterWatch: RBXScriptConnection? = nil

local function kind(cameraType: Enum.CameraType): Logic.Kind
	if cameraType == Enum.CameraType.Custom then
		return "Custom"
	elseif cameraType == Enum.CameraType.Scriptable then
		return "Scriptable"
	end
	return "Other"
end

local core = Logic.core({
	camera = function(): any
		return workspace.CurrentCamera
	end,
	humanoid = function(): any
		local character = player.Character
		local found = character and character:FindFirstChildOfClass("Humanoid")
		return if found and found.Parent ~= nil then found else nil
	end,
	getType = function(camera: any): Logic.Kind
		return kind((camera :: Camera).CameraType)
	end,
	setType = function(camera: any, want: Logic.Kind)
		if want == "Custom" then
			(camera :: Camera).CameraType = Enum.CameraType.Custom
		elseif want == "Scriptable" then
			(camera :: Camera).CameraType = Enum.CameraType.Scriptable
		end
	end,
	getSubject = function(camera: any): any
		return (camera :: Camera).CameraSubject
	end,
	setSubject = function(camera: any, humanoid: any)
		(camera :: Camera).CameraSubject = humanoid :: Humanoid
	end,
	defer = function(fn: () -> ())
		task.defer(fn)
	end,
	delay = function(seconds: number, fn: () -> ())
		task.delay(seconds, fn)
	end,
	warn = function(message: string)
		if RunService:IsStudio() then
			warn(message)
		end
	end,
})

local function watch(camera: Camera?)
	if watched == camera then
		return
	end
	for _, connection in watchers do
		connection:Disconnect()
	end
	table.clear(watchers)
	watched = camera
	if camera then
		table.insert(watchers, camera:GetPropertyChangedSignal("CameraType"):Connect(core.propertyChanged))
		table.insert(watchers, camera:GetPropertyChangedSignal("CameraSubject"):Connect(core.propertyChanged))
	end
end

-- R206: no WaitForChild timeout. Any Humanoid added to the CURRENT character (however late) re-points the camera;
-- a late Humanoid on an obsolete character is ignored (and the core only ever reads player.Character anyway).
local function onCharacter(character: Model)
	if characterWatch then
		characterWatch:Disconnect()
	end
	characterWatch = character.ChildAdded:Connect(function(child)
		if child:IsA("Humanoid") and player.Character == character then
			core.humanoidAdded()
		end
	end)
	core.characterAdded()
end

function CameraFollow.start()
	if started then
		return
	end
	started = true
	player.CharacterAdded:Connect(onCharacter)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watch(workspace.CurrentCamera)
		core.cameraChanged()
	end)
	watch(workspace.CurrentCamera)
	if player.Character then
		onCharacter(player.Character)
	end
	core.refresh()
end

function CameraFollow.refresh()
	core.refresh()
end

function CameraFollow.hold(reason: string, frame: ((camera: Camera, replaced: boolean) -> ())?)
	CameraFollow.start()
	core.hold(
		reason,
		if frame
			then function(camera: any, replaced: boolean)
				frame(camera :: Camera, replaced)
			end
			else nil
	)
end

function CameraFollow.release(reason: string)
	CameraFollow.start()
	core.release(reason)
end

function CameraFollow.held(): boolean
	return core.held()
end

function CameraFollow.status(): Logic.Status
	return core.status()
end

return CameraFollow
