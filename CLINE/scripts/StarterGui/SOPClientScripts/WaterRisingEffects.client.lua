-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SOPClientScripts.WaterRisingEffects (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v313 (Tab, Oct 18 2026, overnight): CALMER rise (the owner: "the water is too much rn"). The screen wash while the water rises
-- is gentler (blur 5 -> 1.5 at the top, softer darkening / blue tint) and the red danger pulse past 70% is a soft edge glow
-- that breathes every ~2.4 s instead of a full-screen red flash every 0.8 s. Same triggers, fighters only, visual only.
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

-- v80 (Tab): this script runs again on every respawn (RespawnTime is 0.6 s). The previous run's effects stay behind in
-- Lighting / PlayerGui, frozen at whatever they showed when you died, so dying while the water rose left the lobby blurred,
-- tinted (and red if past 70%) until you rejoined, and it stacked each death. Remove the previous run's copies first.
pcall(function()
    for _, child in ipairs(Lighting:GetChildren()) do
        if child.Name == "WaterFX" or child.Name == "WaterRisingBlur" then child:Destroy() end
    end
    local pg0 = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
    if pg0 then
        for _, child in ipairs(pg0:GetChildren()) do
            if child.Name == "WaterDangerFlash" then child:Destroy() end
        end
    end
end)

-- Separate effects (do not touch existing underwater ones)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "WaterFX"
cc.Parent = Lighting

local blur = Instance.new("BlurEffect")
blur.Name = "WaterRisingBlur"
blur.Size = 0
blur.Parent = Lighting

-- Red danger flash overlay
local flashGui = Instance.new("ScreenGui")
flashGui.Name = "WaterDangerFlash"
flashGui.IgnoreGuiInset = true
flashGui.ResetOnSpawn = false
flashGui.DisplayOrder = 50
flashGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 5)

local flashFrame = Instance.new("Frame")
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundColor3 = Color3.fromRGB(200, 20, 20)
flashFrame.BackgroundTransparency = 1
    pcall(function() flashGui.FlashTopBottom.BackgroundTransparency = 1 end)
flashFrame.BorderSizePixel = 0
flashFrame.Parent = flashGui
-- v313: the red only shows at the screen's edges (clear middle): a gradient that is fully see-through in the centre.
pcall(function()
    local g = Instance.new("UIGradient")
    g.Name = "EdgeOnly"
    g.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.16, 0.75), NumberSequenceKeypoint.new(0.3, 1),
        NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(0.84, 0.75), NumberSequenceKeypoint.new(1, 0),
    })
    g.Parent = flashFrame
    local f2 = flashFrame:Clone()
    f2.Name = "FlashTopBottom"
    f2.EdgeOnly.Rotation = 90
    f2.Parent = flashGui
end)

local waterLevel = 0
local active = false

local function resetEffects()
    active = false
    waterLevel = 0
    TweenService:Create(cc, TweenInfo.new(0.8), {
        Brightness = 0,
        Contrast = 0,
        Saturation = 0,
        TintColor = Color3.fromRGB(255, 255, 255)
    }):Play()
    TweenService:Create(blur, TweenInfo.new(0.8), { Size = 0 }):Play()
    flashFrame.BackgroundTransparency = 1
    pcall(function() flashGui.FlashTopBottom.BackgroundTransparency = 1 end)
end

local function updateEffects(level)
    local t = level / 100
    cc.Brightness = -t * 0.05 -- v313 calmer (v312 -.12 / .18 / .12, tint -35/-45, blur 5)
    cc.Contrast = t * 0.08
    cc.Saturation = t * 0.04
    cc.TintColor = Color3.fromRGB(255 - t * 18, 255 - t * 22, 255)
    blur.Size = t * 1.5
end

event.OnClientEvent:Connect(function(action, text)
    if action == "SuddenDeath" or action == "WaterRising" then
        active = true
        waterLevel = 0
    elseif action == "WaterLevel" then
        waterLevel = tonumber(text) or 0
        -- v295 (bug lab): only for a fighter. The server sends the water level to EVERY client, so a player already knocked
        -- out (or AFK / just joined) got the blue tint, the blur and the red danger flash on their LOBBY screen.
        if active and Players.LocalPlayer:GetAttribute("InRound") == true then
            updateEffects(waterLevel)
        end
    elseif action == "ResetToLobby" or action == "Winner" then
        resetEffects()
    end
end)

task.spawn(function()
    while true do
        if active and waterLevel > 70 and Players.LocalPlayer:GetAttribute("InRound") == true then -- v295 (bug lab): fighters only
            -- v313: a slow soft breath at the screen edges (v312: full screen to 0.65 every 0.8 s)
            local f2 = flashGui:FindFirstChild("FlashTopBottom")
            local info = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            TweenService:Create(flashFrame, info, { BackgroundTransparency = 0.55 }):Play()
            if f2 then TweenService:Create(f2, info, { BackgroundTransparency = 0.55 }):Play() end
            task.wait(1)
            TweenService:Create(flashFrame, info, { BackgroundTransparency = 1 }):Play()
            if f2 then TweenService:Create(f2, info, { BackgroundTransparency = 1 }):Play() end
            task.wait(1.4)
        else
            task.wait(0.5)
        end
    end
end)

-- v199 (Tab): runs once per session now (it used to restart on every respawn). A respawn still starts you with clean
-- effects, exactly like the fresh copy did: no tint, no blur, no red flash until the next rise.
Players.LocalPlayer.CharacterAdded:Connect(function()
    active = false
    waterLevel = 0
    cc.Brightness = 0
    cc.Contrast = 0
    cc.Saturation = 0
    cc.TintColor = Color3.fromRGB(255, 255, 255)
    blur.Size = 0
    flashFrame.BackgroundTransparency = 1
    pcall(function() flashGui.FlashTopBottom.BackgroundTransparency = 1 end)
end)
-- v295 (bug lab): knocked out / out of the round = clean screen at once (the tint and blur used to stay on in the lobby)
Players.LocalPlayer:GetAttributeChangedSignal("InRound"):Connect(function()
    if Players.LocalPlayer:GetAttribute("InRound") ~= true then
        active = false
        waterLevel = 0
        cc.Brightness = 0
        cc.Contrast = 0
        cc.Saturation = 0
        cc.TintColor = Color3.fromRGB(255, 255, 255)
        blur.Size = 0
        flashFrame.BackgroundTransparency = 1
    pcall(function() flashGui.FlashTopBottom.BackgroundTransparency = 1 end)
    end
end)
