--!strict
-- Client entry: wires server events into State, then starts controllers and UI.
-- The client only shows things and sends intents; the server decides every outcome.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Auras = require(script.Parent.Vfx.Auras)
local CameraFollow = require(script.Parent.Controllers.CameraFollow)
local CharacterSelect = require(script.Parent.UI.CharacterSelect)
local CombatFx = require(script.Parent.Controllers.CombatFx)
local HeroIntro = require(script.Parent.UI.HeroIntro)
local Hud = require(script.Parent.UI.Hud)
local Input = require(script.Parent.Controllers.Input)
local Motion = require(script.Parent.Controllers.Motion)
local MoveAudio = require(script.Parent.Vfx.MoveAudio)
local Nameplates = require(script.Parent.UI.Nameplates)
local Onboarding = require(script.Parent.UI.Onboarding)
local Net = require(script.Parent.Net)
local Quality = require(script.Parent.Controllers.Quality)
local Settings = require(script.Parent.UI.Settings)
local SettingsSync = require(script.Parent.Controllers.SettingsSync)
local Shop = require(script.Parent.UI.Shop)
local State = require(script.Parent.State)

local player = Players.LocalPlayer

-- Our HUD replaces the default health bar and backpack (retry: CoreGui may not be ready on frame one).
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

Net.FighterState.On(function(data)
	State.fighter:set({
		Hero = data.Hero,
		Hp = data.Hp,
		Guard = data.Guard,
		Evasive = data.Evasive,
		Surge = data.Surge,
		SurgeActive = data.SurgeActive,
		SurgeLeft = data.SurgeLeft,
		Phase = data.Phase,
		Combo = data.Combo,
		Cooldowns = data.Cooldowns,
		Statuses = data.Statuses,
		ReceivedAt = os.clock(),
	})
end)

local firstProfile = true
Net.Profile.On(function(data)
	State.profile:set({
		Shards = data.Shards,
		Equipped = data.Equipped,
		Owned = data.Owned,
		Kos = data.Kos,
		Bonked = data.Bonked,
	})
	if firstProfile then
		firstProfile = false
		State.selectOpen:set(true) -- greet new sessions with the hero showcase
	end
end)

Net.Shop.On(function(data)
	State.shop:set({ passes = data.Passes, skins = data.Skins, aura = data.Aura, koEffect = data.KoEffect })
end)

Net.KoFeed.On(function(data)
	State.koFeed:fire({ attacker = data.Attacker, victim = data.Victim })
end)

Net.Notice.On(function(data)
	State.notice:fire(data.Text)
end)

-- R133: like the server, one controller failing to start must not stop the rest (a red error, then go on).
local function start(name: string, controller: { start: () -> () })
	local ok, err = xpcall(function(): string?
		controller.start()
		return nil
	end, function(problem: any): string
		return debug.traceback(tostring(problem), 2)
	end)
	if not ok then
		task.spawn(error, `[Boot] client {name}.start() FAILED, the others keep starting:\n{err}`, 0)
	end
end
start("CameraFollow", CameraFollow) -- R205: first, so the camera follows the avatar even if a UI fails
start("Quality", Quality)
start("Motion", Motion)
start("Input", Input)
start("CombatFx", CombatFx)
start("MoveAudio", MoveAudio) -- gap 10: movement audio, ambience, Surge music, the SFX / Music buses
start("Hud", Hud)
start("Nameplates", Nameplates) -- graphics-r1: pooled overheads (UI Study P1)
start("HeroIntro", HeroIntro) -- graphics-r1 item 8: the intro card after a confirmed pick
start("CharacterSelect", CharacterSelect)
start("Shop", Shop)
start("Settings", Settings) -- codex/ui-overhaul-r1: the gear panel (Flashing Lights, Camera Motion, volumes)
SettingsSync.start(function(p) -- roblox-dev/progress-save
	Net.SaveSettings.Fire(SettingsSync.flat(p))
end)
Onboarding.onFinished(function() -- roblox-dev/onboarding: finished or skipped, remember it
	SettingsSync.markTutorialDone()
end)
start("Onboarding", Onboarding) -- roblox-dev/onboarding: first-time tutorial (P0-6)

-- R133, Studio only: playtest tools can press controls through the real Input -> Net path, because synthetic
-- mouse clicks may never reach ContextActionService. From the command bar in the Client view:
--   game.Players.LocalPlayer.PlayerScripts.StarshardDevInput:Fire("M1")          -- tap (down + up)
--   game.Players.LocalPlayer.PlayerScripts.StarshardDevInput:Fire("Block", true)  -- hold / release
if RunService:IsStudio() then
	local devInput = Instance.new("BindableEvent")
	devInput.Name = "StarshardDevInput"
	devInput.Event:Connect(function(action: Input.Action, down: boolean?)
		if down == nil then
			Input.press(action, true)
			Input.press(action, false)
		else
			Input.press(action, down)
		end
	end)
	devInput.Parent = player:WaitForChild("PlayerScripts")
	-- ui-roster-combined, Studio only (same gate): UI checks / screenshots without synthetic mouse clicks.
	--   game.Players.LocalPlayer.PlayerScripts.StarshardDevUi:Fire("Combo", 7)     -- HUD hit counter at 7, as if the
	--                                                                              -- server confirmed 7 hits (display only)
	--   game.Players.LocalPlayer.PlayerScripts.StarshardDevUi:Fire("Shop")         -- same as the SHOP button
	--   game.Players.LocalPlayer.PlayerScripts.StarshardDevUi:Fire("Settings")     -- same as the gear (toggles)
	--   game.Players.LocalPlayer.PlayerScripts.StarshardDevUi:Fire("Close")        -- closes Shop and Settings
	--   game.Players.LocalPlayer.PlayerScripts.StarshardDevUi:Fire("Play")         -- PLAY on the selected picker card
	local devUi = Instance.new("BindableEvent")
	devUi.Name = "StarshardDevUi"
	devUi.Event:Connect(function(command: string, value: any)
		if command == "Combo" and type(value) == "number" and value >= 0 then
			State.comboHit:fire(math.floor(value))
		elseif command == "Shop" then
			Shop.request()
		elseif command == "Settings" then
			Settings.toggle()
		elseif command == "Close" then
			State.shopOpen:set(false)
			State.settingsOpen:set(false)
		elseif command == "Play" and State.selectOpen:get() then
			CharacterSelect.devPlay()
		end
	end)
	devUi.Parent = player:WaitForChild("PlayerScripts")
end

-- Raid preview: the Sovereign Null intro effect (no fight in v0.1).
local previewing = false
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "RaidPreview" or previewing then
		return
	end
	local anchor: Instance? = prompt.Parent
	if not anchor or not anchor:IsA("BasePart") then
		return
	end
	previewing = true
	Auras.bossIntro(anchor.Position + Vector3.new(0, 0, -14), function()
		State.banner:fire({
			title = "SOVEREIGN NULL",
			subtitle = "Raid boss · coming soon",
			color = Color3.fromRGB(150, 90, 255),
		})
	end)
	task.delay(6, function()
		previewing = false
	end)
end)
