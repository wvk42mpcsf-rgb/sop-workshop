-- Survive On Pillars: Attempt Snapshot pass.
-- Ephemeral local recap only. No new remotes, saves, rewards, respawn, or server logic.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_attempt_snapshot_pass.luau <input.rbxl> <output.rbxl>")
local game = roblox.deserializePlace(fs.readFile(input))
local function required(path, className)
    local node = game
    for part in string.gmatch(path, "[^%.]+") do node = node and node:FindFirstChild(part) end
    assert(node, "missing exact instance path: " .. path)
    if className then assert(node:IsA(className), path .. " is not " .. className) end
    if node:IsA("Script") or node:IsA("LocalScript") then assert(node.Disabled ~= true, path .. " is disabled") end
    return node
end
local function replaceOnce(script, label, old, new)
    local src = script.Source
    local at, endAt = string.find(src, old, 1, true)
    assert(at, label .. " expected exactly one match, got 0")
    assert(not string.find(src, old, endAt + 1, true), label .. " expected exactly one match, got at least 2")
    script.Source = string.sub(src, 1, at - 1) .. new .. string.sub(src, endAt + 1)
end

local hud = required("StarterGui.SOPClientScripts.RoundUILocalScript", "LocalScript")
replaceOnce(hud, "attempt snapshot UI insertion",
    'local event = RS:WaitForChild("RoundUIEvent", 10)',
    [[local event = RS:WaitForChild("RoundUIEvent", 10)

-- v1414: Attempt Snapshot, a short local learn-and-replay card. It only reports cues this client already saw.
local attemptStartAt = nil
local attemptCue = "ROUND START"
local attemptSeq = 0
local attemptCard = new("Frame", {
    Name = "AttemptSnapshot",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.70),
    Size = UDim2.fromOffset(430, 156),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 45,
    Parent = screen,
})
corner(attemptCard, 22)
stroke(attemptCard, 4.5, Color3.fromRGB(17, 17, 21))
gradient(attemptCard, {{0, Color3.fromRGB(255, 255, 255)}, {1, Color3.fromRGB(235, 242, 255)}})
local attemptHeader = new("Frame", {
    Position = UDim2.fromOffset(6, 6),
    Size = UDim2.new(1, -12, 0, 38),
    BackgroundColor3 = Color3.fromRGB(255, 120, 105),
    BorderSizePixel = 0,
    ZIndex = 46,
    Parent = attemptCard,
})
corner(attemptHeader, 15)
stroke(attemptHeader, 2.5, Color3.fromRGB(17, 17, 21))
gradient(attemptHeader, {{0, Color3.fromRGB(255, 160, 135)}, {1, Color3.fromRGB(235, 65, 80)}})
local attemptTitle = new("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.FredokaOne,
    Text = "YOU SURVIVED",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 23,
    ZIndex = 47,
    Parent = attemptHeader,
})
textStroke(attemptTitle, 2.5, Color3.fromRGB(17, 17, 21))
local attemptStats = new("TextLabel", {
    Position = UDim2.fromOffset(16, 51),
    Size = UDim2.new(1, -32, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.FredokaOne,
    Text = "0s IN THE ROUND",
    TextColor3 = Color3.fromRGB(25, 30, 45),
    TextSize = 21,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 46,
    Parent = attemptCard,
})
local attemptCueLabel = new("TextLabel", {
    Position = UDim2.fromOffset(16, 80),
    Size = UDim2.new(1, -32, 0, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.FredokaOne,
    Text = "LAST CUE  ROUND START",
    TextColor3 = Color3.fromRGB(30, 145, 245),
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 46,
    Parent = attemptCard,
})
local attemptTip = new("TextLabel", {
    Position = UDim2.fromOffset(16, 108),
    Size = UDim2.new(1, -32, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.FredokaOne,
    Text = "NEXT ATTEMPT  WATCH THE CUE BEFORE MOVING",
    TextColor3 = Color3.fromRGB(80, 88, 105),
    TextSize = 13,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 46,
    Parent = attemptCard,
})
textStroke(attemptStats, 2, Color3.fromRGB(255, 255, 255))
textStroke(attemptCueLabel, 1.5, Color3.fromRGB(255, 255, 255))
local attemptScale = new("UIScale", { Scale = HS(), Parent = attemptCard })
local function hideAttemptSnapshot()
    attemptSeq += 1
    attemptCard.Visible = false
    attemptScale.Scale = HS()
end
local function showAttemptSnapshot()
    attemptSeq += 1
    local my = attemptSeq
    local elapsed = math.max(0, math.floor(os.clock() - (attemptStartAt or os.clock())))
    attemptStats.Text = "" .. elapsed .. "s IN THE ROUND"
    attemptCueLabel.Text = "LAST CUE  " .. string.upper(attemptCue or "ROUND START")
    attemptCard.Visible = true
    attemptScale.Scale = 0.86 * HS()
    TweenService:Create(attemptScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = HS() }):Play()
    task.delay(4.2, function()
        if my ~= attemptSeq then return end
        local tw = TweenService:Create(attemptScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.86 * HS() })
        tw:Play()
        tw.Completed:Connect(function() if my == attemptSeq then attemptCard.Visible = false attemptScale.Scale = HS() end end)
    end)
end]])
replaceOnce(hud, "round start snapshot state",
    'elseif action == "RoundStart" then\n\t\tfighting = true',
    'elseif action == "RoundStart" then\n\t\tfighting = true\n\t\tattemptStartAt = os.clock()\n\t\tattemptCue = "ROUND START"\n\t\thideAttemptSnapshot()')
replaceOnce(hud, "sudden death snapshot cue",
    'elseif action == "SuddenDeath" then',
    'elseif action == "SuddenDeath" then\n\t\tattemptCue = "SUDDEN DEATH"')
replaceOnce(hud, "water rising snapshot cue",
    'elseif action == "WaterRising" then',
    'elseif action == "WaterRising" then\n\t\tattemptCue = "WATER RISING"')
replaceOnce(hud, "show snapshot after elimination",
    'sfx("KO", 0.5)',
    'sfx("KO", 0.5)\n\t\t\t\t\t\tshowAttemptSnapshot()')
replaceOnce(hud, "hide snapshot on winner",
    'elseif action == "Winner" then',
    'elseif action == "Winner" then\n\t\t\thideAttemptSnapshot()')
replaceOnce(hud, "hide snapshot on reset",
    'elseif action == "ResetToLobby" then',
    'elseif action == "ResetToLobby" then\n\t\t\thideAttemptSnapshot()')
assert(string.find(hud.Source, "AttemptSnapshot", 1, true), "attempt snapshot UI missing")
assert(string.find(hud.Source, "showAttemptSnapshot()", 1, true), "attempt snapshot show hook missing")
assert(string.find(hud.Source, "LAST CUE", 1, true), "attempt cue label missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. hud:GetFullName() .. " (ephemeral Attempt Snapshot only)")
print("No remotes, saves, rewards, respawn, round pacing, economy, or server systems changed")
