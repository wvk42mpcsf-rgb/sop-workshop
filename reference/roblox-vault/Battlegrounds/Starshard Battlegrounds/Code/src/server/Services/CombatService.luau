--!strict
-- First-pass server authority: validates intents, schedules attacks, queries hitboxes,
-- and runs every hit through the same server damage/block/cap pipeline.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local HitboxService = require(script.Parent.HitboxService)
local ProjectileService = require(script.Parent.ProjectileService)
local ShieldService = require(script.Parent.ShieldService)
local CounterService = require(script.Parent.CounterService)
local MobilityService = require(script.Parent.MobilityService)

local CombatService = {}
local MOVE_RATE = 12
local TOKEN_BURST = 8
local BLOCK_SPEED_SCALE = 0.4
local GUARD_REGEN_PER_SECOND = 15
local PARRY_WINDOW = 0.18
local PARRY_COOLDOWN = 1.5
local AUTO_BREAK_SECONDS = 2.4
local COMBO_RESET_SECONDS = 2.4

local M1 = {
    Damage = { 0.03, 0.03, 0.03, 0.04 },
    Startup = 0.16,
    Active = 0.08,
    Recovery = 0.24,
    Stun = 0.40,
    GuardDamage = 12,
    Hitbox = { Size = Vector3.new(5, 5, 5), Offset = CFrame.new(0, 0, -3.25), MaxTargets = 1, MaxRange = 9 },
}

local states: { [Model]: any } = {}
local registeredMoves: { [string]: { [string]: any } } = {}
local intentRemote: RemoteEvent? = nil
local feedbackRemote: RemoteEvent? = nil
local started = false

local function serverNow(): number
    return Workspace:GetServerTimeNow()
end

local function snapshot(state: any)
    if state.player and feedbackRemote then
        (feedbackRemote :: RemoteEvent):FireClient(state.player, {
            kind = "State",
            state = state.status,
            guard = state.guard,
            guardMax = 100,
            combo = state.m1Index,
            surge = state.surgeMeter,
            evasive = state.evasiveMeter,
        })
    end
end

local function newState(character: Model, player: Player?): any
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root:IsA("BasePart") then
        return nil
    end
    local state = {
        character = character,
        player = player,
        humanoid = humanoid,
        root = root,
        status = "Idle",
        actionSerial = 0,
        busyUntil = 0,
        stunUntil = 0,
        invulnerableUntil = 0,
        cooldowns = {},
        m1Index = 0,
        lastM1 = 0,
        blocking = false,
        blockStartedAt = 0,
        parryReadyAt = 0,
        parryUsed = false,
        guard = 100,
        lastGuardAt = serverNow(),
        blockReadyAt = 0,
        combos = {},
        tokens = TOKEN_BURST,
        tokenAt = serverNow(),
        surgeMeter = 0,
        evasiveMeter = 0,
        baseWalkSpeed = humanoid.WalkSpeed,
        ragdollUntil = 0,
    }
    states[character] = state
    character:SetAttribute("CombatState", "Idle")
    return state
end

local function getState(character: Model): any
    local existing = states[character]
    if existing and existing.humanoid.Parent and existing.root.Parent then
        return existing
    end
    return newState(character, Players:GetPlayerFromCharacter(character))
end

local function setStatus(state: any, status: string)
    state.status = status
    state.character:SetAttribute("CombatState", status)
    snapshot(state)
end

local function setWalkSpeed(state: any, speed: number)
    if state.humanoid.Parent then
        state.humanoid.WalkSpeed = math.max(0, speed)
    end
end

local function restoreFromStun(state: any, serial: number)
    task.delay(math.max(0, state.stunUntil - serverNow()), function()
        if states[state.character] ~= state or state.actionSerial ~= serial or state.humanoid.Health <= 0 then
            return
        end
        if serverNow() >= state.stunUntil and state.status == "Stunned" then
            state.invulnerableUntil = math.max(state.invulnerableUntil, serverNow() + 0.75)
            setWalkSpeed(state, state.baseWalkSpeed)
            setStatus(state, "Recovering")
            task.delay(0.75, function()
                if states[state.character] == state and state.status == "Recovering" and state.humanoid.Health > 0 then
                    setStatus(state, "Idle")
                end
            end)
        end
    end)
end

local function stun(state: any, duration: number)
    local now = serverNow()
    state.actionSerial += 1
    state.blocking = false
    state.stunUntil = math.max(state.stunUntil, now + duration)
    setWalkSpeed(state, 0)
    setStatus(state, "Stunned")
    restoreFromStun(state, state.actionSerial)
end

local function inFront(victim: any, attackerRoot: BasePart): boolean
    local delta = attackerRoot.Position - victim.root.Position
    if delta.Magnitude < 0.001 then
        return true
    end
    return victim.root.CFrame.LookVector:Dot(delta.Unit) >= 0
end

local function blockHit(attackerState: any, victimState: any, spec: any, now: number): boolean
    if not victimState.blocking or not inFront(victimState, attackerState.root) or spec.Unblockable then
        return false
    end
    if not victimState.parryUsed and now - victimState.blockStartedAt <= PARRY_WINDOW and now >= victimState.parryReadyAt then
        victimState.parryUsed = true
        victimState.parryReadyAt = now + PARRY_COOLDOWN
        victimState.guard = math.min(100, victimState.guard + 30)
        stun(attackerState, 0.6)
        snapshot(victimState)
        return true
    end
    if spec.GuardBreak then
        victimState.guard = 0
    else
        victimState.guard = math.max(0, victimState.guard - (spec.GuardDamage or 12))
    end
    victimState.lastGuardAt = now
    if victimState.guard <= 0 then
        victimState.blocking = false
        victimState.blockReadyAt = now + 3
        stun(victimState, 1.0)
    else
        snapshot(victimState)
    end
    return true
end

local function applyHit(attackerState: any, victimCharacter: Model, spec: any, comboIndex: number)
    local victimState = getState(victimCharacter)
    if not victimState or victimState.humanoid.Health <= 0 or victimState.character == attackerState.character then
        return
    end
    local now = serverNow()
    local mobilityIFrame = victimCharacter:GetAttribute("MobilityInvulnerableUntil")
    if now < victimState.invulnerableUntil or (typeof(mobilityIFrame) == "number" and now < mobilityIFrame) or victimState.status == "SurgeCinematic" or victimState.status == "KO" then
        return
    end

    if CounterService.Consume(victimCharacter) then
        stun(attackerState, 0.65)
        victimState.surgeMeter = math.min(100, victimState.surgeMeter + 8)
        snapshot(victimState)
        return
    end

    local attackerKey = attackerState.character
    local combo = victimState.combos[attackerKey]
    if not combo or now - combo.lastHit >= COMBO_RESET_SECONDS then
        combo = { startedAt = now, lastHit = now, hits = 0, damage = 0 }
        victimState.combos[attackerKey] = combo
    elseif now - combo.startedAt >= AUTO_BREAK_SECONDS and victimState.status == "Stunned" then
        victimState.combos[attackerKey] = nil
        victimState.invulnerableUntil = now + 0.8
        victimState.blocking = false
        setWalkSpeed(victimState, victimState.baseWalkSpeed)
        setStatus(victimState, "Recovering")
        task.delay(0.8, function()
            if states[victimState.character] == victimState and victimState.status == "Recovering" then
                setStatus(victimState, "Idle")
            end
        end)
        return
    end

    if blockHit(attackerState, victimState, spec, now) then
        return
    end

    local maxComboDamage = victimState.humanoid.MaxHealth * (attackerState.character:GetAttribute("SurgeActive") == true and 0.45 or 0.35)
    local requested = victimState.humanoid.MaxHealth * spec.Damage
    local damageBudget = math.min(requested, math.max(0, maxComboDamage - combo.damage))
    if damageBudget <= 0 then
        return
    end

    local damage = ShieldService.Absorb(victimCharacter, damageBudget)
    if damage <= 0 then
        return
    end

    combo.hits += 1
    combo.lastHit = now
    combo.damage += damage
    victimState.lastAttacker = attackerState.player
    victimState.evasiveMeter = math.min(100, victimState.evasiveMeter + damage * 0.5)
    attackerState.surgeMeter = math.min(100, attackerState.surgeMeter + damage * 100 / 260)

    victimState.humanoid:TakeDamage(damage)
    if spec.Knockback and spec.Knockback > 0 then
        local direction = (victimState.root.Position - attackerState.root.Position)
        if direction.Magnitude > 0.001 then
            victimState.root:ApplyImpulse(direction.Unit * spec.Knockback * victimState.root.AssemblyMass)
        end
    end

    if spec.RagdollTime and spec.RagdollTime > 0 then
        victimState.actionSerial += 1
        victimState.blocking = false
        victimState.ragdollUntil = now + spec.RagdollTime
        victimState.humanoid.PlatformStand = true
        setStatus(victimState, "Ragdolled")
        local serial = victimState.actionSerial
        task.delay(spec.RagdollTime, function()
            if states[victimState.character] == victimState and victimState.actionSerial == serial and victimState.humanoid.Health > 0 then
                victimState.humanoid.PlatformStand = false
                victimState.invulnerableUntil = serverNow() + 0.75
                setStatus(victimState, "Recovering")
                task.delay(0.75, function()
                    if states[victimState.character] == victimState and victimState.status == "Recovering" then
                        setStatus(victimState, "Idle")
                    end
                end)
            end
        end)
    else
    local decay = 0.9 ^ math.max(0, combo.hits - 1)
        stun(victimState, math.max(0.15, spec.Stun * decay))
    end
    snapshot(attackerState)
end

local function rateAllowed(state: any): boolean
    local now = serverNow()
    local elapsed = math.max(0, now - state.tokenAt)
    state.tokens = math.min(TOKEN_BURST, state.tokens + elapsed * MOVE_RATE)
    state.tokenAt = now
    if state.tokens < 1 then
        return false
    end
    state.tokens -= 1
    return true
end

local function runMove(attackerState: any, spec: any, slot: string, comboIndex: number?)
    local now = serverNow()
    if now < attackerState.busyUntil or attackerState.status == "Stunned" or attackerState.status == "Ragdolled" or attackerState.status == "KO" then
        return
    end
    local readyAt = attackerState.cooldowns[slot] or 0
    if now < readyAt then
        return
    end
    attackerState.cooldowns[slot] = now + (spec.Cooldown or 0)
    attackerState.blocking = false
    attackerState.actionSerial += 1
    local serial = attackerState.actionSerial
    local startup = math.clamp(spec.Startup, 0.05, 2.5)
    local active = math.clamp(spec.Active, 0.03, 1.0)
    local recovery = math.clamp(spec.Recovery, 0.05, 3.0)
    attackerState.busyUntil = now + startup + active + recovery
    setStatus(attackerState, "Attacking")

    task.spawn(function()
        task.wait(startup)
        if states[attackerState.character] ~= attackerState or attackerState.actionSerial ~= serial or attackerState.humanoid.Health <= 0 then
            return
        end
        if spec.ProjectileKey then
            local projectile = spec.ProjectileSpec or {}
            ProjectileService.Launch(attackerState.character, {
                Speed = projectile.Speed or 110,
                Radius = projectile.Radius or 1.5,
                Lifetime = projectile.Lifetime or 3,
                MaxTargets = projectile.MaxTargets or spec.MaxTargets or 1,
                Pierce = projectile.Pierce == true,
                VisualKey = spec.ProjectileKey,
            }, function(target)
                applyHit(attackerState, target, spec, comboIndex or 1)
            end, function(payload)
                if feedbackRemote then
                    (feedbackRemote :: RemoteEvent):FireAllClients(payload)
                end
            end, function(payload)
                if feedbackRemote then
                    (feedbackRemote :: RemoteEvent):FireAllClients(payload)
                end
            end)
        end
        if spec.ShieldKey then
            ShieldService.Grant(attackerState.character, spec.Shield, spec.Active)
        end
        if spec.CounterKey then
            CounterService.Arm(attackerState.character, spec.CounterDuration or spec.Active)
        end
        if spec.MobilityKey then
            MobilityService.Activate(attackerState.character, spec.MobilityKey)
        end
        if spec.Damage <= 0 or spec.ProjectileKey then
            task.wait(active + recovery)
            if states[attackerState.character] == attackerState and attackerState.actionSerial == serial and attackerState.humanoid.Health > 0 then
                attackerState.busyUntil = 0
                setStatus(attackerState, "Idle")
            end
            return
        end
        local finishAt = serverNow() + active
        local hit: { [Model]: boolean } = {}
        while serverNow() <= finishAt do
            if states[attackerState.character] ~= attackerState or attackerState.actionSerial ~= serial or attackerState.humanoid.Health <= 0 then
                return
            end
            for _, target in HitboxService.Query(attackerState.character, spec.Hitbox) do
                if not hit[target] then
                    hit[target] = true
                    applyHit(attackerState, target, spec, comboIndex or 1)
                end
            end
            task.wait(0.04)
        end
        task.wait(recovery)
        if states[attackerState.character] == attackerState and attackerState.actionSerial == serial and attackerState.humanoid.Health > 0 then
            attackerState.busyUntil = 0
            setStatus(attackerState, "Idle")
        end
    end)
end

local function moveSpecFor(player: Player, action: string): any
    local hero = player:GetAttribute("HeroId")
    if typeof(hero) ~= "string" then
        return nil
    end
    local heroMoves = registeredMoves[hero]
    return heroMoves and heroMoves[action] or nil
end

function CombatService.RegisterMove(heroId: string, slot: string, spec: any): (boolean, string?)
    if typeof(heroId) ~= "string" or #heroId < 1 or #heroId > 40 then
        return false, "invalid hero id"
    end
    if not ({ Skill1 = true, Skill2 = true, Skill3 = true, Skill4 = true })[slot] then
        return false, "invalid slot"
    end
    if typeof(spec) ~= "table" or typeof(spec.Damage) ~= "number" or spec.Damage < 0 or spec.Damage > 0.45 then
        return false, "invalid move damage"
    end
    if typeof(spec.Hitbox) ~= "table" or typeof(spec.Hitbox.Size) ~= "Vector3" or typeof(spec.Hitbox.Offset) ~= "CFrame" then
        return false, "invalid hitbox"
    end
    for _, key in { "Startup", "Active", "Recovery", "Stun", "Cooldown" } do
        if typeof(spec[key]) ~= "number" or spec[key] < 0 then
            return false, "invalid timing: " .. key
        end
    end
    if spec.Startup > 2.5 or spec.Active > 1 or spec.Recovery > 3 or spec.Stun > 2.4 or spec.Cooldown > 60 then
        return false, "move timing exceeds server limits"
    end
    if spec.Hitbox.Size.X > 40 or spec.Hitbox.Size.Y > 40 or spec.Hitbox.Size.Z > 40 then
        return false, "hitbox exceeds server limits"
    end
    registeredMoves[heroId] = registeredMoves[heroId] or {}
    registeredMoves[heroId][slot] = spec
    return true, nil
end

local function onIntent(player: Player, action: any, ...: any)
    if select("#", ...) ~= 0 or typeof(action) ~= "string" or #action > 24 then
        return
    end
    local character = player.Character
    if not character then
        return
    end
    local state = getState(character)
    if not state or state.humanoid.Health <= 0 then
        return
    end

    -- Always accept release to avoid a stuck server-side block, even after a rate-limit burst.
    if action == "BlockEnd" then
        if state.blocking then
            state.blocking = false
            setWalkSpeed(state, state.baseWalkSpeed)
            if state.status == "Blocking" then
                setStatus(state, "Idle")
            end
        end
        return
    end
    if not rateAllowed(state) then
        return
    end

    if action == "BlockStart" then
        if state.status ~= "Idle" or serverNow() < state.busyUntil or serverNow() < state.blockReadyAt then
            return
        end
        state.blocking = true
        state.blockStartedAt = serverNow()
        state.parryUsed = false
        state.baseWalkSpeed = state.humanoid.WalkSpeed
        setWalkSpeed(state, state.baseWalkSpeed * BLOCK_SPEED_SCALE)
        setStatus(state, "Blocking")
        return
    end

    if action == "M1" then
        local now = serverNow()
        if now < state.busyUntil or state.status == "Stunned" or state.status == "Ragdolled" or state.status == "KO" then
            return
        end
        if state.status == "Blocking" then
            state.blocking = false
            setWalkSpeed(state, state.baseWalkSpeed)
        end
        if now - state.lastM1 > 1.4 or state.m1Index >= 4 then
            state.m1Index = 1
        else
            state.m1Index = math.max(1, state.m1Index + 1)
        end
        state.lastM1 = now
        local index = state.m1Index
        local spec = {
            Damage = M1.Damage[index],
            Startup = M1.Startup,
            Active = M1.Active,
            Recovery = index == 4 and 0.35 or M1.Recovery,
            Stun = index == 4 and 0.75 or 0.40,
            GuardDamage = 12,
            Knockback = index == 4 and 55 or 0,
            RagdollTime = index == 4 and 0.85 or 0,
            Hitbox = M1.Hitbox,
        }
        runMove(state, spec, "M1", index)
        return
    end

    if action == "Skill1" or action == "Skill2" or action == "Skill3" or action == "Skill4" then
        local spec = moveSpecFor(player, action)
        if spec then
            runMove(state, spec, action, 1)
        end
        return
    end

    -- Unknown or not-yet-implemented actions (Dash, Evasive, Surge, etc.) are ignored.
end

function CombatService.Start()
    if started then
        return
    end
    started = true
    local folder = ReplicatedStorage:FindFirstChild("CombatNetwork")
    if folder and not folder:IsA("Folder") then
        error("ReplicatedStorage.CombatNetwork must be a Folder")
    end
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "CombatNetwork"
        folder.Parent = ReplicatedStorage
    end

    local intent = folder:FindFirstChild("Intent")
    if intent and not intent:IsA("RemoteEvent") then
        error("CombatNetwork.Intent must be a RemoteEvent")
    end
    if not intent then
        intent = Instance.new("RemoteEvent")
        intent.Name = "Intent"
        intent.Parent = folder
    end

    local feedback = folder:FindFirstChild("Feedback")
    if feedback and not feedback:IsA("RemoteEvent") then
        error("CombatNetwork.Feedback must be a RemoteEvent")
    end
    if not feedback then
        feedback = Instance.new("RemoteEvent")
        feedback.Name = "Feedback"
        feedback.Parent = folder
    end

    intentRemote = intent :: RemoteEvent
    feedbackRemote = feedback :: RemoteEvent
    (intentRemote :: RemoteEvent).OnServerEvent:Connect(onIntent)

    local function attach(player: Player)
        player.CharacterAdded:Connect(function(character)
            task.defer(function()
                local state = newState(character, player)
                if state then
                    state.humanoid.Died:Once(function()
                        state.actionSerial += 1
                        state.blocking = false
                        state.status = "KO"
                        state.character:SetAttribute("CombatState", "KO")
                        states[state.character] = nil
                    end)
                end
            end)
        end)
        if player.Character then
            task.defer(function()
                local state = newState(player.Character :: Model, player)
                if state then
                    state.humanoid.Died:Once(function()
                        state.actionSerial += 1
                        state.blocking = false
                        state.status = "KO"
                        state.character:SetAttribute("CombatState", "KO")
                        states[state.character] = nil
                    end)
                end
            end)
        end
    end

    task.spawn(function()
        while true do
            task.wait(0.25)
            local now = serverNow()
            for _, state in states do
                if not state.blocking and state.guard < 100 and state.humanoid.Health > 0 and now - state.lastGuardAt >= 1.2 then
                    state.guard = math.min(100, state.guard + GUARD_REGEN_PER_SECOND * 0.25)
                    if now - (state.lastGuardSnapshot or 0) >= 1 then
                        state.lastGuardSnapshot = now
                        snapshot(state)
                    end
                end
            end
        end
    end)

    for _, player in Players:GetPlayers() do
        attach(player)
    end
    Players.PlayerAdded:Connect(attach)
    Players.PlayerRemoving:Connect(function(player)
        if player.Character then
            states[player.Character] = nil
        end
    end)
end

return CombatService

