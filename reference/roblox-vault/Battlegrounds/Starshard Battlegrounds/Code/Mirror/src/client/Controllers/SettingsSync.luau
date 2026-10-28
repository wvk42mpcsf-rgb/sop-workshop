--!strict
-- roblox-dev/progress-save: the client half of the settings save. Once the server's SavedSet_<attr> values arrive
-- (Services/SettingsSave), applies them to the Settings attributes once, then sends later changes (and the
-- tutorial-done flag) back at most every SaveConfig.SendEvery seconds. The sender is injected by the hook
-- (a Blink event), so with no hook this controller does nothing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SaveConfig = require(ReplicatedStorage.Shared.SaveConfig)
local SaveSchema = require(ReplicatedStorage.Shared.Logic.SaveSchema)
local SettingsModel = require(ReplicatedStorage.Shared.Logic.SettingsModel)

export type Payload = { settings: { [string]: number | boolean }, tutorialDone: boolean }

local SettingsSync = {}

local player = Players.LocalPlayer
local sender: ((Payload) -> ())? = nil
local tutorialDone = false
local queued = false
local applied = false

local function payload(): Payload
	local settings = {}
	for _, row in SettingsModel.ROWS do
		settings[row.id] = SettingsModel.read(row, player:GetAttribute(row.attribute))
	end
	return { settings = settings, tutorialDone = tutorialDone or player:GetAttribute("Save_TutorialDone") == true }
end

local function queue()
	if queued or not applied or not sender then
		return
	end
	queued = true
	task.delay(SaveConfig.SendEvery, function()
		queued = false
		local send = sender
		if send then
			send(payload())
		end
	end)
end

local function apply()
	if applied then
		return
	end
	local state = player:GetAttribute("Save_State")
	if state ~= "ready" and state ~= "readonly" then
		return
	end
	applied = true
	for _, row in SettingsModel.ROWS do
		local saved = player:GetAttribute("SavedSet_" .. row.attribute)
		if saved ~= nil then
			player:SetAttribute(row.attribute, SettingsModel.read(row, saved))
		end
	end
	if tutorialDone then -- finished before the save was ready: send it now
		queue()
	end
end

-- The Blink struct for a payload (the hook's sender fires Net.SaveSettings with this).
function SettingsSync.flat(p: Payload): any
	return SaveSchema.toFlat(p)
end

-- The tutorial finished or was skipped: remember it (the hook calls this from Onboarding.onFinished).
function SettingsSync.markTutorialDone()
	tutorialDone = true
	queue()
end

function SettingsSync.start(send: ((Payload) -> ())?)
	if sender ~= nil or send == nil then
		return
	end
	sender = send
	player:GetAttributeChangedSignal("Save_State"):Connect(apply)
	apply()
	for _, row in SettingsModel.ROWS do
		player:GetAttributeChangedSignal(row.attribute):Connect(queue)
	end
end

return SettingsSync
