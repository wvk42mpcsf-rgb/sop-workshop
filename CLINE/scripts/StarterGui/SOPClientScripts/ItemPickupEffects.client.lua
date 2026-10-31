-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterGui.SOPClientScripts.ItemPickupEffects (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

local player = game.Players.LocalPlayer
if not player then return end

local function createPickupEffect(position, color)
    -- Flash of particles using a simple part
    local effect = Instance.new("Part")
    effect.Anchored = true
    effect.CanCollide = false
    effect.Size = Vector3.new(0.5, 0.5, 0.5)
    effect.Shape = Enum.PartType.Ball
    effect.Material = Enum.Material.Neon
    effect.Color = color or Color3.fromRGB(255, 255, 100)
    effect.CFrame = CFrame.new(position)
    effect.Parent = workspace
    
    -- Expand and fade
    game.TweenService:Create(effect, TweenInfo.new(0.5), {
        Size = Vector3.new(4, 4, 4),
        Transparency = 1
    }):Play()
    
    game.Debris:AddItem(effect, 1)
end

-- Listen for item received events
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 10) -- v311: was FindFirstChild once (a slow join = no pickup burst all session)
if event then
    event.OnClientEvent:Connect(function(action, text)
        if action == "ItemReceived" then
            local char = player.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                createPickupEffect(char.HumanoidRootPart.Position, Color3.fromRGB(100, 255, 100))
            end
        end
    end)
end
