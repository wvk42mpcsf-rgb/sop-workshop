# v1377 source pack 34

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0382-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/camera_shake.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `02d100fbbbdab266da00c9c44942e3fed6e1d21d02582c3850506bd880c2ae8f`.

````lua
local RunService = game:GetService("RunService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local Shake = require("../pkg/Shake")

local activeShakes = {}
local totalShakeCF = CFrame.identity

local function updateCamera()
  if #activeShakes == 0 then
    return
  end

  local camera = workspace.CurrentCamera

  if not RunService:IsRunning() then
    camera.CFrame *= totalShakeCF:Inverse()

    -- I <3 THE STUDIO CAMERA SYSTEM !!!! YAYAY AIHU;S H;GDFAH GSDFL
    local cf = camera.CFrame
    local rx, ry = cf:ToOrientation()

    -- NO HAX ALLOWED!!!!!!!
    camera.CFrame = CFrame.new(cf.Position) * CFrame.fromOrientation(rx, ry, 0)
  end

  local totalPos = vector.zero
  local totalRot = CFrame.identity

  local stillActive = {}

  for _, v in activeShakes do
    if v.done then
      continue
    end

    totalPos += v.pos
    totalRot *= CFrame.Angles(v.rot.x, v.rot.y, v.rot.z)

    table.insert(stillActive, v)
  end

  activeShakes = stillActive

  local total = CFrame.new(totalPos) * totalRot

  if not RunService:IsRunning() then
    totalShakeCF = total
  end

  camera.CFrame *= total
end

local camera_shake = {}

local conn
local lastCameraCf

function camera_shake.init()
  if conn then
    return
  end

  if RunService:IsRunning() then
    conn = RunService.Heartbeat:Connect(function()
      if not lastCameraCf then
        return
      end

      workspace.CurrentCamera.CFrame = lastCameraCf
    end)
  end

  RunService:BindToRenderStep("forge_updateCameraShake", Enum.RenderPriority.Last.Value + 1, updateCamera)
end

function camera_shake.deinit()
  if conn then
    conn:Disconnect()
    conn = nil
  end

  RunService:UnbindFromRenderStep("forge_updateCameraShake")
end

function camera_shake.emit(ref: RayValue, scope: types.scope)
  local emitDelay = attr.get(ref, "EmitDelay", 0)
  local emitDuration = attr.get(ref, "EmitDuration", 0)

  local falloff = attr.get(ref, "Falloff", 30)

  local amplitude = attr.get(ref, "Amplitude", 2.5)
  local frequency = attr.get(ref, "Frequency", 0.2)

  local fadeInTime = attr.get(ref, "FadeInTime", 0.3)
  local fadeOutTime = attr.get(ref, "FadeOutTime", 2)
  local sustainTime = attr.get(ref, "SustainTime", 1)

  local posInfluence = attr.get(ref, "PositionInfluence", vector.one)
  local rotInfluence = attr.get(ref, "RotationInfluence", vector.one * 0.2)

  local speedStart = attr.get(ref, "Speed_Start", 1)
  local speedEnd = attr.get(ref, "Speed_End", 1)

  local sustained = emitDuration > 0

  local shake = Shake.new()
  shake.Sustain = sustained
  shake.Amplitude = amplitude
  shake.Frequency = frequency
  shake.FadeInTime = fadeInTime
  shake.FadeOutTime = fadeOutTime
  shake.SustainTime = sustainTime
  shake.PositionInfluence = posInfluence
  shake.RotationInfluence = rotInfluence

  local currentSpeed = 1

  local elapsed = 0

  shake.TimeFunction = function()
    return elapsed
  end

  if speedStart ~= speedEnd then
    local speedTween = tween.fromParams(
      attr.get(ref, "Speed_Curve", utility.default_bezier),
      attr.get(ref, "Speed_Duration", 0.1),
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  table.insert(
    scope,
    RunService.RenderStepped:Connect(function(deltaTime)
      elapsed += deltaTime * currentSpeed
    end)
  )

  local obj = {
    done = false,
    pos = vector.zero,
    rot = vector.zero,
  }

  task.wait(emitDelay)

  table.insert(activeShakes, obj)

  local thread = coroutine.running()

  shake:BindToRenderStep(Shake.NextRenderName(), utility.RENDER_PRIORITY + scope.depth, function(pos, rot, isDone)
    local camera = workspace.CurrentCamera

    lastCameraCf = camera.CFrame

    local origin = ref:FindFirstAncestorOfClass("Attachment") or ref:FindFirstAncestorWhichIsA("BasePart")

    if origin then
      local originCFrame = utility.getTransformedOriginExtents(origin)
      local originPosition = originCFrame and originCFrame.Position or origin.Position

      local alpha = 1 - math.clamp((camera.CFrame.Position - originPosition).Magnitude / falloff, 0, 1)

      pos *= alpha
      rot *= alpha
    end

    obj.pos = pos
    obj.rot = rot
    obj.done = isDone

    if isDone then
      lastCameraCf = nil
      task.spawn(thread)
    end
  end)

  shake:Start()

  if sustained then
    task.wait(emitDuration)
    shake:StopSustain()
  end

  if not obj.done then
    coroutine.yield()
  end
end

return camera_shake
````

## s0383-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/lightning.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e7e6cd995a481b9269b0f22369bffb43da125dc819871c71a1270c35a02b138c`.

````lua
--!nolint LocalShadow
local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")
local bezier_common = require("../mod/common/bezier")

local Bezier = require("../obj/Bezier")
local Promise = require("../pkg/Promise")
local ObjectCache = require("../obj/ObjectCache")

local lightning = {}

local part_cache: ObjectCache.ObjectCache?

function lightning.init(cache)
  part_cache = cache
end

function lightning.deinit()
  part_cache = nil
end

local function readLightningAttributes(ref: Attachment)
  return {
    -- lightning
    segments = math.max(attr.get(ref, "Segments", 8), 2),
    jaggedness = attr.getRange(ref, "Jaggedness", NumberRange.new(0.5, 1), NumberRange.new(0, math.huge)),
    offsetScale = attr.get(ref, "OffsetScale", 1),
    refreshRate = attr.get(ref, "RefreshRate", 15),
    independentSegments = attr.get(ref, "IndependentSegments", false),
    refreshDuringDissipate = attr.get(ref, "RefreshDuringDissipate", false),
    nestedEffectMode = attr.getEnum(ref, "NestedEffectMode", "None", { "None", "All", "Head", "Tail" }),

    -- color
    colorSequence = attr.get(ref, "Color", ColorSequence.new(Color3.new(1, 1, 1))),
    colorEasingData = attr.get(ref, "Color_Curve", utility.linear_bezier),
    colorDuration = attr.get(ref, "Color_Duration", 1),

    -- transparency
    transparencyStart = attr.get(ref, "Transparency_Start", 0),
    transparencyEnd = attr.get(ref, "Transparency_End", 0),

    -- fill
    fillColorSequence = attr.get(ref, "Fill_Color", ColorSequence.new(Color3.new(1, 1, 1))),
    fillColorEasingData = attr.get(ref, "Fill_Color_Curve", utility.linear_bezier),
    fillColorDuration = attr.get(ref, "Fill_Color_Duration", 1),
    fillTransparencyStart = attr.get(ref, "Fill_Transparency_Start", 1),
    fillTransparencyEnd = attr.get(ref, "Fill_Transparency_End", 1),
    fillDepthMode = attr.getEnum(ref, "Fill_DepthMode", "Occluded", { "AlwaysOnTop", "Occluded" }),

    -- fade-in
    fadeInStart = attr.get(ref, "Fade_In_Start", 1),
    fadeInDuration = attr.get(ref, "Fade_In_Duration", 0),
    fadeInCurveData = attr.get(ref, "Fade_In_Curve", utility.default_bezier),

    -- fade-out
    fadeOutEnd = attr.get(ref, "Fade_Out_End", 1),
    fadeOutDuration = attr.get(ref, "Fade_Out_Duration", 0),
    fadeOutCurveData = attr.get(ref, "Fade_Out_Curve", utility.default_bezier),

    -- length
    lengthStart = attr.get(ref, "Length_Start", 1),
    lengthEnd = attr.get(ref, "Length_End", 1),

    -- dissipation
    dissipateMode = attr.getEnum(ref, "Dissipate_Mode", "None", { "None", "Retract", "Scale" }),
    dissipateDuration = attr.get(ref, "Dissipate_Duration", 0.5),
    dissipateCurveData = attr.get(ref, "Dissipate_Curve", utility.default_bezier),

    -- width
    widthStart = attr.get(ref, "Width_Start", 2),
    widthEnd = attr.get(ref, "Width_End", 0.2),
  }
end

local function createSegmentStates(count: number)
  local states = {}

  for j = 1, count do
    states[j] = {
      birthTime = nil,
      initialWidth = nil,
      initialTransparency = nil,
      wasVisible = false,
    }
  end

  return states
end

local function computeJaggedOffset(
  rng: Random,
  jaggedness: NumberRange,
  offsetScale: number,
  segLength: number,
  right: Vector3,
  up: Vector3
)
  local jaggedAmount = rng:NextNumber(jaggedness.Min, jaggedness.Max)
  local maxOffset = segLength * 0.8

  local offsetMag = math.min(jaggedAmount * offsetScale * segLength, maxOffset)
  local angle = rng:NextNumber(0, math.pi * 2)

  return (right * math.cos(angle) + up * math.sin(angle)) * offsetMag
end

local function generateLightningPoints(
  rng: Random,
  segments: number,
  getPos: (number) -> Vector3,
  jaggedness: NumberRange,
  offsetScale: number
)
  local points = table.create(segments + 1)
  local invSegments = 1 / segments

  points[1] = getPos(0)

  local prevPos = points[1]

  for j = 1, segments - 1 do
    local t = j * invSegments
    local pos = getPos(t)

    local nextT = math.min(t + 0.01, 1)
    local tangent = getPos(nextT) - pos

    tangent = if tangent.Magnitude > 0.001 then tangent.Unit else Vector3.yAxis

    local right, up = bezier_common.getPerpendicularVectors(tangent)
    local segmentLength = (pos - prevPos).Magnitude

    local offset = computeJaggedOffset(rng, jaggedness, offsetScale, segmentLength, right, up)

    pos = pos + offset
    prevPos = pos

    points[j + 1] = pos
  end

  points[segments + 1] = getPos(1)

  return points
end

local function generateProjectilePoints(
  rng: Random,
  segments: number,
  tailPos: Vector3,
  headPos: Vector3,
  jaggedness: NumberRange,
  offsetScale: number,
  fallbackDir: Vector3
)
  local points = table.create(segments + 1)
  local invSegments = 1 / segments

  local pathDir = headPos - tailPos
  local pathLength = pathDir.Magnitude

  local tangent = if pathLength > 0.001 then pathDir / pathLength else fallbackDir

  local right, up = bezier_common.getPerpendicularVectors(tangent)
  local segLength = pathLength * invSegments

  points[1] = tailPos

  for j = 1, segments - 1 do
    local t = j * invSegments

    local pos = tailPos:Lerp(headPos, t)
    local offset = computeJaggedOffset(rng, jaggedness, offsetScale, segLength, right, up)

    points[j + 1] = pos + offset
  end

  points[segments + 1] = headPos

  return points
end

export type TransitionState = {
  curvedTailT: number,
  curvedLengthT: number,
  boltLength: number,
  transitionBuffer: number,
  distanceTraveled: number,
  jaggedOffsets: { Vector3 }?,
}

local function getBlendedPosition(
  t: number,
  getPos: (number) -> Vector3,
  straightTailPos: Vector3,
  straightHeadPos: Vector3,
  state: TransitionState
): Vector3
  -- per-point transition alpha
  local pointExitDistance = (1 - t) * state.boltLength
  local pointOvershoot = state.distanceTraveled - pointExitDistance
  local pointAlpha = math.clamp(pointOvershoot / state.transitionBuffer, 0, 1)

  -- curved position on sliding bezier
  local bezierProgress = math.min(state.distanceTraveled / state.boltLength, 1) * state.curvedLengthT
  local bezierT = math.min(1, state.curvedTailT + t * state.curvedLengthT + bezierProgress)

  local curvedPos = getPos(bezierT)

  -- straight position
  local straightPos = straightTailPos:Lerp(straightHeadPos, t)

  return curvedPos:Lerp(straightPos, pointAlpha)
end

local function generateTransitionPoints(
  rng: Random,
  segments: number,
  getPos: (number) -> Vector3,
  straightTailPos: Vector3,
  straightHeadPos: Vector3,
  jaggedness: NumberRange,
  offsetScale: number,
  fallbackDir: Vector3,
  state: TransitionState
)
  local points = table.create(segments + 1)
  local offsets = table.create(segments + 1)

  local invSegments = 1 / segments

  local straightDir = straightHeadPos - straightTailPos
  local straightLength = straightDir.Magnitude

  local tangent = if straightLength > 0.001 then straightDir / straightLength else fallbackDir
  local right, up = bezier_common.getPerpendicularVectors(tangent)

  local segLength = straightLength * invSegments

  for j = 0, segments do
    local t = j * invSegments
    local basePos = getBlendedPosition(t, getPos, straightTailPos, straightHeadPos, state)

    if j == 0 or j == segments then
      points[j + 1] = basePos
      offsets[j + 1] = Vector3.zero
    else
      local offset = computeJaggedOffset(rng, jaggedness, offsetScale, segLength, right, up)

      points[j + 1] = basePos + offset
      offsets[j + 1] = offset
    end
  end

  return points, offsets
end

local function updateTransitionPoints(
  segments: number,
  getPos: (number) -> Vector3,
  straightTailPos: Vector3,
  straightHeadPos: Vector3,
  state: TransitionState
): { Vector3 }
  local points = table.create(segments + 1)

  local invSegments = 1 / segments
  local offsets = state.jaggedOffsets

  for j = 0, segments do
    local t = j * invSegments
    local basePos = getBlendedPosition(t, getPos, straightTailPos, straightHeadPos, state)

    points[j + 1] = basePos + (if offsets then offsets[j + 1] else Vector3.zero)
  end

  return points
end

local function isTransitionComplete(state: TransitionState): boolean
  return state.distanceTraveled >= state.boltLength + state.transitionBuffer
end

function lightning.emit(ref: Attachment, refObj: Part, scope: types.scope, mustEmit: boolean?)
  local root = ref:FindFirstChild("Points")

  if not root or not root:IsA("Attachment") or not part_cache then
    return
  end

  local common = bezier_common.readCommonAttributes(ref)
  local attrs = readLightningAttributes(ref)

  local drawFunc = bezier_common.drawFuncMap[common.shapeType]
    and bezier_common.drawFuncMap[common.shapeType][common.shapeStyle]

  if not drawFunc then
    return
  end

  local useDuration = common.emitDuration > 0

  task.wait(common.emitDelay)

  if useDuration and not mustEmit then
    attr.trigger(ref, "Enabled", true)

    if common.speedStart ~= common.speedEnd then
      attr.setState(ref, "SpeedTweening", true)

      table.insert(
        scope,
        tween.fromParams(
          attr.get(ref, "Speed_Curve", utility.default_bezier),
          attr.get(ref, "Speed_Duration", 0.1),
          function(alpha, deltaTime)
            attr.setState(ref, "SpeedOverride", utility.lerp(common.speedStart, common.speedEnd, alpha))
            return deltaTime
          end,
          nil,
          function()
            attr.setState(ref, "SpeedTweening", nil)
          end
        )
      )
    end

    task.wait(common.emitDuration)

    attr.trigger(ref, "Enabled", false)
    attr.clearState(ref)

    return
  end

  if common.emitCount <= 0 then
    return
  end

  local parent = bezier_common.validateParent(ref)

  if not parent then
    return
  end

  local originCFrame, originSize = utility.getTransformedOriginExtents(parent)

  if not originCFrame then
    return
  end

  local endPoint, endT1 = bezier_common.findEndAttachments(ref)
  local points = utility.getBezierPoints(root)

  local rng = Random.new()
  local baseBezier = not endPoint and Bezier.new(points)

  local colorEasingBezier = Bezier.new(utility.deserializePath(attrs.colorEasingData), 0)
  local fillColorEasingBezier = Bezier.new(utility.deserializePath(attrs.fillColorEasingData), 0)

  local fadeInEasingBezier = Bezier.new(utility.deserializePath(attrs.fadeInCurveData), 0)
  local fadeOutEasingBezier = Bezier.new(utility.deserializePath(attrs.fadeOutCurveData), 0)

  local hitboxParams = bezier_common.createHitboxParams({
    enabled = common.hitboxEnabled,
    collisionGroup = common.hitboxCollisionGroup,
    filterTag = common.hitboxFilterTag,
    filterType = common.hitboxFilterType,
    ignoreCanCollide = common.hitboxIgnoreCanCollide,
  }, parent, root)

  local promises = {}

  for _ = 1, common.emitCount do
    local duration = rng:NextNumber(common.duration.Min, common.duration.Max)
    local lifetime = common.projectileEnabled
      and rng:NextNumber(common.projectileLifetime.Min, common.projectileLifetime.Max)

    table.insert(
      promises,
      Promise.new(function(resolve)
        local cf = bezier_common.calculateEmissionCFrame(originCFrame, originSize, {
          face = common.face,
          spreadAngle = common.spreadAngle,
          mirror = common.mirror,
          mirrorRot = common.mirrorRot,
          partial = common.partial,
          emissionDirection = common.emissionDirection,
        }, drawFunc, rng, endPoint, parent:IsA("Attachment"))

        local bezier = baseBezier or bezier_common.createBezierWithEndpoint(points, cf, endPoint, endT1)
        local getPos = bezier_common.createPosGetter(bezier, points, cf, endPoint, true)

        -- create segment parts
        local segmentRealParts = table.create(attrs.segments)
        local segmentCacheIds = table.create(attrs.segments)

        local segmentState = createSegmentStates(attrs.segments)

        local invSegments = 1 / attrs.segments
        local segmentBounds = table.create(attrs.segments)

        for j = 1, attrs.segments do
          segmentBounds[j] = {
            start = (j - 1) * invSegments,
            finish = j * invSegments,
          }
        end

        if not part_cache then
          resolve()
          return
        end

        -- create a highlight container if needed
        local useHighlight = attrs.fillTransparencyStart < 1 or attrs.fillTransparencyEnd < 1

        local highlight: Highlight?
        local containerModel: Model?

        if useHighlight then
          local container = Instance.new("Model")
          container.Name = "LightningContainer"
          container.Parent = workspace.Terrain
          containerModel = container

          local hl = Instance.new("Highlight")
          hl.Adornee = container
          hl.FillColor = bezier_common.getColorWithEasingOklab(attrs.fillColorSequence, 0, fillColorEasingBezier)
          hl.FillTransparency = attrs.fillTransparencyStart
          hl.OutlineTransparency = 1
          hl.DepthMode = Enum.HighlightDepthMode[attrs.fillDepthMode]
          hl.Parent = container

          highlight = hl
        end

        -- determine which segments get nested effects
        local function shouldEmitNested(segmentIndex: number): boolean
          local mode = attrs.nestedEffectMode

          if mode == "All" then
            return true
          elseif mode == "Head" then
            return segmentIndex == attrs.segments
          elseif mode == "Tail" then
            return segmentIndex == 1
          end

          return false
        end

        local emitOnFinish = if attrs.nestedEffectMode ~= "None"
          then scope.effects.prepareEmitOnFinish(refObj, scope)
          else nil

        -- track segments that need nested effect emission
        local nestedSegments = {}
        local nestedEffectChildren = {}

        -- create segment parts
        for j = 1, attrs.segments do
          local cacheId = utility.getRandomId()

          local objAbstr = part_cache:get(cacheId)
          local obj = objAbstr._getReal()

          utility.copyProperties(refObj, obj, utility.COPY_PART_PROPERTIES)

          obj.Size = Vector3.new(attrs.widthStart, attrs.widthStart, 1)

          obj.Anchored = true
          obj.CanQuery = false
          obj.CanTouch = false
          obj.CanCollide = false

          if useHighlight and containerModel then
            obj.Parent = containerModel
          end

          if shouldEmitNested(j) then
            local clone = refObj:Clone()

            for _, child in clone:GetChildren() do
              child.Parent = obj

              if attrs.nestedEffectMode == "Head" then
                table.insert(nestedEffectChildren, child)
              end
            end

            clone:Destroy()

            table.insert(nestedSegments, j)
          end

          segmentRealParts[j] = obj
          segmentCacheIds[j] = cacheId
        end

        -- for Head mode, reparent children to segment 1 initially
        local currentNestedParentIndex = nil

        if attrs.nestedEffectMode == "Head" and #nestedEffectChildren > 0 then
          for _, child in nestedEffectChildren do
            child.Parent = segmentRealParts[1]
          end
          currentNestedParentIndex = 1
        end

        -- cleanup
        table.insert(scope, function()
          if part_cache then
            for j = 1, attrs.segments do
              part_cache:free(segmentCacheIds[j])
            end

            if containerModel then
              containerModel:Destroy()
            end
          end
        end)

        local effectContainer = containerModel or refObj

        -- animation state
        local finished = false

        local currentSpeed = common.speedStart
        local currentWidth = attrs.widthStart
        local currentLength = attrs.lengthStart
        local currentTransparency = attrs.transparencyStart
        local currentFillTransparency = attrs.fillTransparencyStart

        local currentColorAlpha = 0
        local currentFillColorAlpha = 0

        local lastRefreshTime = 0

        local lightningPoints =
          generateLightningPoints(rng, attrs.segments, getPos, attrs.jaggedness, attrs.offsetScale)

        -- emit nested effects
        for _, j in nestedSegments do
          local emitFrom = if attrs.nestedEffectMode == "Head" then 1 else j
          local env = scope.effects.emitNested(segmentRealParts[emitFrom], scope.depth + 1)
          table.insert(promises, env.Finished)
        end

        local lastVelocity = Vector3.zero
        local lastHeadPos = Vector3.zero

        local scaledElapsedTime = 0

        local isDissipating = false

        local currentHeadAlpha = 0

        local dissipateProgress = 0
        local dissipateStartTail = 0

        local dissipateStartWidth = attrs.widthStart
        local currentOriginCFrame = originCFrame

        local projectileDir: Vector3?
        local projectileHeadPos: Vector3?
        local projectileTailPos: Vector3?

        local transitionState: TransitionState?

        local speedTween

        if common.speedStart ~= common.speedEnd and not attr.getState(ref, "SpeedOverride", nil) then
          speedTween = tween.fromParams(
            attr.get(ref, "Speed_Curve", utility.default_bezier),
            attr.get(ref, "Speed_Duration", 0.1),
            function(alpha, deltaTime)
              currentSpeed = utility.lerp(common.speedStart, common.speedEnd, alpha)
              return deltaTime
            end
          )

          table.insert(scope, speedTween)
        end

        local function getEffectiveSpeed()
          return attr.getState(ref, "SpeedOverride", currentSpeed)
        end

        local function isSpeedTweening()
          return if speedTween then speedTween.Connected else attr.getState(ref, "SpeedTweening", false)
        end

        local function getSpeedDelta(deltaTime: number, allowZeroSpeed: boolean?)
          local speed = getEffectiveSpeed()
          currentSpeed = speed

          if speed > 0 then
            return deltaTime * speed
          elseif allowZeroSpeed or isSpeedTweening() then
            return deltaTime * speed
          else
            return nil
          end
        end

        local function getHeadSegmentIndex(): number
          return math.clamp(math.ceil(currentHeadAlpha * attrs.segments), 1, attrs.segments)
        end

        local function shapecast()
          if not common.hitboxEnabled then
            return false
          end

          local headSegment = segmentRealParts[getHeadSegmentIndex()]

          if headSegment and headSegment.Transparency < 1 then
            local result = workspace:GetPartsInPart(headSegment, hitboxParams)

            if result[1] then
              return true
            end
          end

          return false
        end

        -- refresh lightning points based on current state
        local function refreshPoints()
          if projectileHeadPos and projectileTailPos and projectileDir then
            if transitionState and not isTransitionComplete(transitionState) then
              lightningPoints, transitionState.jaggedOffsets = generateTransitionPoints(
                rng,
                attrs.segments,
                getPos,
                projectileTailPos,
                projectileHeadPos,
                attrs.jaggedness,
                attrs.offsetScale,
                projectileDir,
                transitionState
              )
            else
              lightningPoints = generateProjectilePoints(
                rng,
                attrs.segments,
                projectileTailPos,
                projectileHeadPos,
                attrs.jaggedness,
                attrs.offsetScale,
                projectileDir
              )

              if transitionState then
                transitionState.jaggedOffsets = nil
              end
            end
          else
            lightningPoints = generateLightningPoints(rng, attrs.segments, getPos, attrs.jaggedness, attrs.offsetScale)
          end
        end

        -- update points between refreshes during transition
        local function updatePointsBetweenRefreshes(deltaTime: number)
          if transitionState and not isTransitionComplete(transitionState) then
            if transitionState.jaggedOffsets then
              lightningPoints = updateTransitionPoints(
                attrs.segments,
                getPos,
                projectileTailPos :: Vector3,
                projectileHeadPos :: Vector3,
                transitionState
              )
            else
              -- generate offsets on first frame
              lightningPoints, transitionState.jaggedOffsets = generateTransitionPoints(
                rng,
                attrs.segments,
                getPos,
                projectileTailPos :: Vector3,
                projectileHeadPos :: Vector3,
                attrs.jaggedness,
                attrs.offsetScale,
                projectileDir :: Vector3,
                transitionState
              )
            end
          else
            -- fully transitioned, move points along the projectile direction
            local offset = projectileDir * common.projectileSpeed * deltaTime

            for j = 1, #lightningPoints do
              lightningPoints[j] = lightningPoints[j] + offset
            end
          end
        end

        local function updateSegments(
          headAlpha: number,
          tailAlphaOverride: number?,
          scaledDelta: number,
          allowRefresh: boolean?,
          widthOverride: number?
        )
          local currentTime = os.clock()

          currentHeadAlpha = headAlpha

          local tailAlpha = tailAlphaOverride or math.max(0, headAlpha - currentLength)
          local effectiveWidth = widthOverride or currentWidth

          -- refresh lightning points
          if allowRefresh ~= false and attrs.refreshRate > 0 then
            local refreshInterval = 1 / attrs.refreshRate
            lastRefreshTime += scaledDelta

            if lastRefreshTime >= refreshInterval then
              refreshPoints()
              lastRefreshTime = 0
            end
          end

          -- update each segment
          for j = 1, attrs.segments do
            local state = segmentState[j]

            local bounds = segmentBounds[j]
            local segment = segmentRealParts[j]

            local segStart = bounds.start
            local segEnd = bounds.finish

            local isVisible = segEnd > tailAlpha and segStart < headAlpha

            if not isVisible then
              segment.Transparency = 1

              if state.wasVisible then
                state.wasVisible = false
                state.birthTime = nil
                state.initialWidth = nil
                state.initialTransparency = nil
              end
            else
              if not state.wasVisible then
                state.wasVisible = true
                state.birthTime = currentTime
                state.initialWidth = currentWidth
                state.initialTransparency = currentTransparency
              end

              -- color
              segment.Color =
                bezier_common.getColorWithEasingOklab(attrs.colorSequence, currentColorAlpha, colorEasingBezier)

              -- transparency with fade in/out
              local baseTransparency = if attrs.independentSegments and state.initialTransparency
                then state.initialTransparency
                else currentTransparency

              local fadeInAlpha = if attrs.fadeInDuration > 0
                then math.clamp(scaledElapsedTime / attrs.fadeInDuration, 0, 1)
                else 1

              local fadeInEased = 1 - fadeInEasingBezier:getEase(fadeInAlpha).y
              local fadeInTransparency = utility.lerp(attrs.fadeInStart, baseTransparency, fadeInEased)

              local fadeOutTransparency = baseTransparency

              if isDissipating and attrs.fadeOutDuration > 0 then
                local fadeOutAlpha = math.clamp(dissipateProgress / attrs.fadeOutDuration, 0, 1)
                local fadeOutEased = 1 - fadeOutEasingBezier:getEase(fadeOutAlpha).y

                fadeOutTransparency = utility.lerp(baseTransparency, attrs.fadeOutEnd, fadeOutEased)
              end

              segment.Transparency = if fadeInAlpha < 1
                then fadeInTransparency
                elseif isDissipating then fadeOutTransparency
                else baseTransparency

              -- width
              local useWidth

              if widthOverride then
                local baseWidth = if attrs.independentSegments and state.initialWidth
                  then state.initialWidth
                  else currentWidth

                useWidth = baseWidth * (if currentWidth > 0 then widthOverride / currentWidth else 0)
              elseif attrs.independentSegments and state.initialWidth then
                useWidth = state.initialWidth
              else
                useWidth = effectiveWidth
              end

              -- geometry
              local p1 = lightningPoints[j]
              local p2 = lightningPoints[j + 1]

              if p1 and p2 then
                local clampedP1 = if segStart < tailAlpha
                  then p1:Lerp(p2, (tailAlpha - segStart) / (segEnd - segStart))
                  else p1

                local clampedP2 = if segEnd > headAlpha
                  then p1:Lerp(p2, (headAlpha - segStart) / (segEnd - segStart))
                  else p2

                local midpoint = (clampedP1 + clampedP2) / 2
                local length = (clampedP2 - clampedP1).Magnitude

                if length > 0.001 then
                  segment.Size = Vector3.new(useWidth, useWidth, length)
                  segment.CFrame = CFrame.lookAt(midpoint, clampedP2)
                end
              end
            end
          end

          -- update fill
          if highlight then
            highlight.FillColor = bezier_common.getColorWithEasingOklab(
              attrs.fillColorSequence,
              currentFillColorAlpha,
              fillColorEasingBezier
            )

            highlight.FillTransparency = currentFillTransparency
          end

          -- reparent nested effect children to current head segment (Head mode)
          if currentNestedParentIndex then
            local headIndex = getHeadSegmentIndex()

            if headIndex ~= currentNestedParentIndex then
              local targetSegment = segmentRealParts[headIndex]

              for _, child in nestedEffectChildren do
                child.Parent = targetSegment
              end

              currentNestedParentIndex = headIndex
            end
          end

          -- track velocity
          local currentHeadPos = getPos(math.min(headAlpha, 1))

          if scaledDelta > 0 then
            lastVelocity = (currentHeadPos - lastHeadPos) / scaledDelta
          end

          lastHeadPos = currentHeadPos
        end

        -- property tweens
        bezier_common.createPropertyTween(scope, ref, "Width", duration, attrs.widthStart, attrs.widthEnd, function(v)
          currentWidth = v
        end, getEffectiveSpeed, speedTween)

        bezier_common.createPropertyTween(
          scope,
          ref,
          "Transparency",
          duration,
          attrs.transparencyStart,
          attrs.transparencyEnd,
          function(v)
            currentTransparency = v
          end,
          getEffectiveSpeed,
          speedTween
        )

        bezier_common.createPropertyTween(
          scope,
          ref,
          "Length",
          duration,
          attrs.lengthStart,
          attrs.lengthEnd,
          function(v)
            currentLength = v
          end,
          getEffectiveSpeed,
          speedTween
        )

        if useHighlight then
          bezier_common.createPropertyTween(
            scope,
            ref,
            "FillTransparency",
            attrs.fillColorDuration,
            attrs.fillTransparencyStart,
            attrs.fillTransparencyEnd,
            function(v)
              currentFillTransparency = v
            end,
            getEffectiveSpeed,
            speedTween
          )
        end

        -- dissipation handler
        local function handleDissipation(
          headAlpha: number,
          startTail: number,
          startWidth: number,
          curveData: string,
          dissipationDuration: number,
          mode: string,
          onComplete: () -> ()
        )
          isDissipating = true
          dissipateStartTail = startTail
          dissipateStartWidth = startWidth

          tween.fromParams(curveData, dissipationDuration, function(alpha, deltaTime, elapsed)
            dissipateProgress = elapsed

            local scaledDelta = deltaTime * getEffectiveSpeed()
            scaledElapsedTime += scaledDelta

            if attrs.refreshDuringDissipate then
              currentColorAlpha = (currentColorAlpha + scaledDelta / attrs.colorDuration) % 1
              currentFillColorAlpha = (currentFillColorAlpha + scaledDelta / attrs.fillColorDuration) % 1
            end

            local tailOverride = if mode == "Retract" then utility.lerp(dissipateStartTail, headAlpha, alpha) else nil
            local widthOverrideVal = if mode == "Scale" then utility.lerp(dissipateStartWidth, 0, alpha) else nil

            updateSegments(headAlpha, tailOverride, scaledDelta, attrs.refreshDuringDissipate, widthOverrideVal)

            return getSpeedDelta(deltaTime, true)
          end, speedTween, onComplete, true, utility.RENDER_PRIORITY + scope.depth)
        end

        local function startDissipation()
          if isDissipating or finished then
            return
          end

          local headAlpha = currentHeadAlpha

          local finishEnv = if emitOnFinish
            then scope.effects.emitOnFinish(emitOnFinish, effectContainer, scope.depth + 1)
            else nil

          local function onDissipationComplete()
            if finished then
              return
            end

            finished = true

            if finishEnv then
              finishEnv.Finished:finally(function()
                resolve()
              end)
            else
              resolve()
            end
          end

          if attrs.dissipateMode ~= "None" then
            handleDissipation(
              headAlpha,
              math.max(0, headAlpha - currentLength),
              currentWidth,
              attrs.dissipateCurveData,
              attrs.dissipateDuration,
              attrs.dissipateMode,
              onDissipationComplete
            )
          elseif attrs.fadeOutDuration > 0 then
            handleDissipation(
              headAlpha,
              math.max(0, headAlpha - currentLength),
              currentWidth,
              attrs.fadeOutCurveData,
              attrs.fadeOutDuration,
              "None",
              onDissipationComplete
            )
          else
            onDissipationComplete()
          end
        end

        -- main animation
        table.insert(
          scope,
          tween.fromParams(
            attr.get(ref, "Easing_Curve", utility.linear_bezier),
            duration,
            function(alpha, deltaTime, elapsed)
              local scaledDelta = deltaTime * getEffectiveSpeed()
              scaledElapsedTime += scaledDelta

              currentColorAlpha = (currentColorAlpha + scaledDelta / attrs.colorDuration) % 1
              currentFillColorAlpha = (currentFillColorAlpha + scaledDelta / attrs.fillColorDuration) % 1

              if common.syncPosition then
                local newOrigin = utility.getTransformedOriginExtents(parent)
                local offset = newOrigin * currentOriginCFrame:Inverse()

                for j = 1, #lightningPoints do
                  lightningPoints[j] =
                    offset:PointToWorldSpace(currentOriginCFrame:PointToObjectSpace(lightningPoints[j]))
                end

                currentOriginCFrame = newOrigin
              end

              updateSegments(alpha, nil, scaledDelta)

              if shapecast() then
                startDissipation()
                return nil
              end

              local speedDelta = getSpeedDelta(deltaTime)

              if speedDelta == nil then
                return nil
              end

              if (common.projectileEnabled and alpha * duration < lifetime) or not common.projectileEnabled then
                return speedDelta
              else
                startDissipation()
                return nil
              end
            end,
            speedTween,
            function()
              if isDissipating or finished then
                return
              end

              -- non-projectile mode
              if not common.projectileEnabled then
                if common.destroyDelay > 0 then
                  tween.fromParams(
                    utility.linear_bezier,
                    common.destroyDelay,
                    function(_, deltaTime)
                      local scaledDelta = deltaTime * getEffectiveSpeed()
                      scaledElapsedTime += scaledDelta

                      currentColorAlpha = (currentColorAlpha + scaledDelta / attrs.colorDuration) % 1
                      currentFillColorAlpha = (currentFillColorAlpha + scaledDelta / attrs.fillColorDuration) % 1

                      updateSegments(1, nil, scaledDelta, true)

                      if shapecast() then
                        startDissipation()
                        return nil
                      end

                      return getSpeedDelta(deltaTime, true)
                    end,
                    speedTween,
                    function()
                      startDissipation()
                    end,
                    true,
                    utility.RENDER_PRIORITY + scope.depth
                  )
                else
                  startDissipation()
                end

                return
              end

              -- projectile mode
              local dir = if common.projectileMatchEnd and endPoint
                then endPoint.WorldCFrame.LookVector
                else lastVelocity.Unit

              if dir ~= dir or dir.Magnitude < 0.001 then
                dir = Vector3.zAxis
              else
                dir = dir.Unit
              end

              local initialHeadPos = getPos(1)
              local initialTailPos = getPos(math.max(0, 1 - currentLength))

              local boltLength = (initialHeadPos - initialTailPos).Magnitude

              local curvedTailT = math.max(0, 1 - currentLength)
              local curvedLengthT = 1 - curvedTailT

              local transitionBuffer = boltLength * 0.3

              -- preserve existing jaggedness offsets from bezier phase
              local existingOffsets = table.create(attrs.segments + 1)

              for j = 0, attrs.segments do
                local t = j / attrs.segments
                local bezierT = curvedTailT + t * curvedLengthT
                local basePos = getPos(bezierT)

                existingOffsets[j + 1] = lightningPoints[j + 1] - basePos
              end

              local state: TransitionState = {
                curvedTailT = curvedTailT,
                curvedLengthT = curvedLengthT,
                boltLength = boltLength,
                transitionBuffer = transitionBuffer,
                distanceTraveled = 0,
                jaggedOffsets = existingOffsets,
              }

              transitionState = state

              tween.timer(lifetime, function(deltaTime, elapsed)
                local scaledDelta = deltaTime * getEffectiveSpeed()
                scaledElapsedTime += scaledDelta

                currentColorAlpha = (currentColorAlpha + scaledDelta / attrs.colorDuration) % 1
                currentFillColorAlpha = (currentFillColorAlpha + scaledDelta / attrs.fillColorDuration) % 1

                local distanceTraveled = elapsed * common.projectileSpeed
                state.distanceTraveled = distanceTraveled

                local currentHeadPos = initialHeadPos + dir * distanceTraveled
                local currentTailPos = currentHeadPos - dir * boltLength

                projectileHeadPos = currentHeadPos
                projectileTailPos = currentTailPos
                projectileDir = dir

                local shouldRefresh = attrs.refreshRate > 0

                if shouldRefresh then
                  lastRefreshTime += scaledDelta

                  if lastRefreshTime >= 1 / attrs.refreshRate then
                    refreshPoints()
                    lastRefreshTime = 0
                  else
                    updatePointsBetweenRefreshes(deltaTime)
                  end
                else
                  updatePointsBetweenRefreshes(deltaTime)
                end

                updateSegments(1, nil, scaledDelta, false)

                if shapecast() then
                  startDissipation()
                  return nil
                end

                if elapsed >= lifetime then
                  return nil
                end

                return getSpeedDelta(deltaTime, true)
              end, speedTween, scope, utility.RENDER_PRIORITY + scope.depth)

              startDissipation()
            end,
            true,
            utility.RENDER_PRIORITY + scope.depth
          )
        )
      end)
    )
  end

  Promise.all(promises):await()
end

return lightning
````

## s0384-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/mesh.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a7a0be7fbf40d3e97786d42ba53808fa1aa1a797c8f8767820c2e6df1c8d42e7`.

````lua
--!nolint LocalShadow
local RunService = game:GetService("RunService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")
local flipbook_common = require("../mod/common/flipbook")

local Oklab = require("../mod/color/Oklab")
local Promise = require("../pkg/Promise")

local rng = Random.new()

local mesh = {}

function mesh.emit(ref: Model, obj: BasePart, scope: types.scope, scale: number, mustEmit: boolean?)
  local start = ref:FindFirstChild("Start")
  local goal = ref:FindFirstChild("End")

  if
    not start
    or not goal
    or not start:IsA("BasePart")
    or not goal:IsA("BasePart")
    or (ref:GetAttribute("Enabled") and not mustEmit)
  then
    return
  end

  local legacy_duration = attr.get(ref, "Duration", 1, true)

  local durationRange = attr.getRange(
    ref,
    "EffectDuration",
    NumberRange.new(legacy_duration, legacy_duration),
    NumberRange.new(0, math.huge)
  )

  local duration = rng:NextNumber(durationRange.Min, durationRange.Max)

  local emitDelay = attr.get(ref, "EmitDelay", 0)
  local destroyDelay = attr.get(ref, "DestroyDelay", 0)
  local emitDuration = attr.get(ref, "EmitDuration", 0)

  local legacy_isFlipbook = attr.get(ref, "Flipbook", false, true)
  local legacy_flipbookFadeOffset = attr.get(ref, "FlipbookFadeOffset", 0, true)

  -- stone age compatibility
  do
    local prefix

    if legacy_isFlipbook or not start:FindFirstChildOfClass("Decal") then
      prefix = "Mesh_"
    else
      prefix = "Decal_"
    end

    local ts = ref:GetAttribute("StartTransparency")

    if ts ~= nil then
      ref:SetAttribute(prefix .. "StartTransparency", ts)
      ref:SetAttribute("StartTransparency", nil)
    end

    local te = ref:GetAttribute("EndTransparency")

    if te ~= nil then
      ref:SetAttribute(prefix .. "EndTransparency", te)
      ref:SetAttribute("EndTransparency", nil)
    end
  end

  local useEmitDuration = ref:GetAttribute("Enabled") ~= nil and ref:HasTag(utility.ENABLED_VFX_TAG) and duration > 0

  local legacy_decalST = attr.get(ref, "Decal_StartTransparency", 0, true)
  local legacy_decalET = attr.get(ref, "Decal_EndTransparency", 0, true)

  local partDefaultTp = 0

  do
    local decal = start and start:FindFirstChildOfClass("Decal")

    if decal then
      partDefaultTp = 1
    end
  end

  local legacy_meshST = attr.get(ref, "Mesh_StartTransparency", partDefaultTp, true)
  local legacy_meshET = attr.get(ref, "Mesh_EndTransparency", partDefaultTp, true)

  local sync = attr.get(ref, "SyncPosition", false)

  local speedStart = attr.get(ref, "Speed_Start", 1)
  local speedEnd = attr.get(ref, "Speed_End", 1)

  local tpStart = attr.get(ref, "Part_Transparency_Start", legacy_meshST)
  local tpEnd = attr.get(ref, "Part_Transparency_End", legacy_meshET)

  local spreadAngle = attr.get(ref, "SpreadAngle", vector.zero)

  local rotSpeedStartRange = attr.getRange(ref, "Part_RotSpeed_Start", NumberRange.new(0, 0))
  local rotSpeedEndRange = attr.getRange(ref, "Part_RotSpeed_End", NumberRange.new(0, 0))

  local rotAroundOrigin = attr.get(ref, "RotAroundOrigin", false)

  local minInitRot = attr.get(ref, "MinInitRot", vector.zero)
  local maxInitRot = attr.get(ref, "MaxInitRot", vector.zero)

  local rotSpeedStart = rng:NextNumber(rotSpeedStartRange.Min, rotSpeedStartRange.Max)
  local rotSpeedEnd = rng:NextNumber(rotSpeedEndRange.Min, rotSpeedEndRange.Max)

  local initRot = vector.create(
    rng:NextNumber(minInitRot.x, maxInitRot.x),
    rng:NextNumber(minInitRot.y, maxInitRot.y),
    rng:NextNumber(minInitRot.z, maxInitRot.z)
  ) * utility.DEG_TO_RAD

  task.wait(emitDelay)

  if useEmitDuration and not mustEmit then
    attr.trigger(ref, "Enabled", true)

    if speedStart ~= speedEnd then
      attr.setState(ref, "SpeedTweening", true)

      table.insert(
        scope,
        tween.fromParams(
          attr.get(ref, "Speed_Curve", utility.default_bezier),
          attr.get(ref, "Speed_Duration", 0.1),
          function(alpha, deltaTime)
            attr.setState(ref, "SpeedOverride", utility.lerp(speedStart, speedEnd, alpha))
            return deltaTime
          end,
          nil,
          function()
            attr.setState(ref, "SpeedTweening", nil)
          end
        )
      )
    end

    task.wait(emitDuration)

    attr.trigger(ref, "Enabled", false)
    attr.clearState(ref)

    return
  end

  local parent = ref:FindFirstAncestorOfClass("Attachment") or start
  local realObj = typeof(obj) == "table" and obj._getReal() or obj

  local origin = utility.getTransformedOriginExtents(parent)
  local goalCFrameOffset = start.CFrame:ToObjectSpace(goal.CFrame)

  local currentSpeed = speedStart
  local currentRotSpeed = rotSpeedStart

  local currentRot = CFrame.fromOrientation(initRot.x, initRot.y, initRot.z)
  local currentCFrame = CFrame.identity

  local spread = CFrame.fromOrientation(
    math.rad(rng:NextNumber(-spreadAngle.x, spreadAngle.x)),
    math.rad(rng:NextNumber(-spreadAngle.y, spreadAngle.y)),
    0
  )

  local function updatePos(deltaTime: number)
    local o = sync and utility.getTransformedOriginExtents(parent) or origin
    local add = initRot:Sign() * currentRotSpeed * deltaTime

    currentRot *= CFrame.fromOrientation(add.x, add.y, add.z)

    local cf

    if rotAroundOrigin then
      cf = o * spread * currentRot * currentCFrame
    else
      cf = o * spread * currentCFrame * currentRot
    end

    cf *= currentRot

    obj.CFrame = cf
  end

  updatePos(0)

  do
    local id = utility.getRandomId()

    RunService:BindToRenderStep(id, utility.RENDER_PRIORITY + scope.depth, updatePos)

    table.insert(scope, function()
      RunService:UnbindFromRenderStep(id)
    end)
  end

  local promises = {}

  local emitOnFinish = scope.effects.prepareEmitOnFinish(obj, scope)

  local env = scope.effects.emitNested(obj, scope.depth + 1)
  table.insert(promises, env.Finished)

  local speedTween

  if speedStart ~= speedEnd and not attr.getState(ref, "SpeedOverride", nil) then
    speedTween = tween.fromParams(
      attr.get(ref, "Speed_Curve", utility.default_bezier),
      attr.get(ref, "Speed_Duration", 0.1),
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  if goalCFrameOffset ~= CFrame.identity then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Part_CFrame_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        currentCFrame = CFrame.identity:Lerp(goalCFrameOffset, alpha)
        return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
      end, speedTween)
    )
  end

  if rotSpeedStart ~= rotSpeedEnd then
    table.insert(
      scope,
      tween.fromParams(
        attr.get(ref, "Part_RotSpeed_Curve", utility.default_bezier),
        duration,
        function(alpha, deltaTime)
          currentRotSpeed = utility.lerp(rotSpeedStart, rotSpeedEnd, alpha)
          return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
        end,
        speedTween
      )
    )
  end

  if tpStart ~= tpEnd then
    table.insert(
      scope,
      tween.fromParams(
        attr.get(ref, "Part_Transparency_Curve", utility.default_bezier),
        duration,
        function(alpha, deltaTime)
          obj.Transparency = utility.lerp(tpStart, tpEnd, alpha)
          return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
        end,
        speedTween
      )
    )
  else
    obj.Transparency = tpStart
  end

  local sizeStart, sizeEnd = start.Size * scale, goal.Size * scale

  if sizeStart ~= sizeEnd then
    local lastSizeAlpha = -1

    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Part_Size_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        local speed = attr.getState(ref, "SpeedOverride", currentSpeed)

        -- reduce size writes
        if math.abs(alpha - lastSizeAlpha) < 0.005 then
          return deltaTime * speed
        end

        lastSizeAlpha = alpha
        obj.Size = sizeStart:Lerp(sizeEnd, alpha)

        return deltaTime * speed
      end, speedTween)
    )
  else
    obj.Size = sizeStart
  end

  local startMesh = start:FindFirstChildOfClass("SpecialMesh")
  local goalMesh = goal:FindFirstChildOfClass("SpecialMesh")

  local objMesh = obj:FindFirstChildOfClass("SpecialMesh")

  if objMesh then
    if startMesh and goalMesh then
      local scaleStart, scaleEnd = startMesh.Scale * scale, goalMesh.Scale * scale

      if scaleStart ~= scaleEnd then
        table.insert(
          scope,
          tween.fromParams(
            attr.get(ref, "Mesh_Scale_Curve", utility.default_bezier),
            duration,
            function(alpha, deltaTime)
              objMesh.Scale = utility.lerp(scaleStart, scaleEnd, alpha)
              return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
            end,
            speedTween
          )
        )
      end
    else
      objMesh.Parent = nil

      table.insert(scope, function()
        objMesh.Parent = realObj
      end)
    end
  end

  local decals, flipbooks, fromToMap = utility.getMeshDecals(ref, obj)

  local longestFlipbookDuration = 0

  if legacy_isFlipbook then
    table.sort(decals, function(a, b)
      local x = a.Name:match("%d+") or 0
      local y = b.Name:match("%d+") or 0

      return tonumber(x) < tonumber(y)
    end)

    local displayDecal = Instance.new("Decal")
    displayDecal.Parent = realObj

    table.insert(scope, displayDecal)

    if legacy_flipbookFadeOffset > 0 then
      if legacy_decalST ~= legacy_decalET then
        table.insert(
          scope,
          tween.fromParams(utility.default_bezier, duration + legacy_flipbookFadeOffset, function(alpha, deltaTime)
            displayDecal.Transparency = utility.lerp(legacy_decalST, legacy_decalET, alpha)
            return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
          end, speedTween)
        )
      end
    end

    table.insert(
      scope,
      tween.fromParams(utility.default_bezier, duration, function(alpha, deltaTime)
        local index = math.max(math.round(#decals * alpha), 1)
        local target = decals[index]

        displayDecal.Texture = target.Texture

        displayDecal.Color3 = target.Color3
        displayDecal.ZIndex = target.ZIndex

        if legacy_flipbookFadeOffset == 0 then
          displayDecal.Transparency = utility.lerp(legacy_decalST, legacy_decalET, alpha)
          displayDecal.ZIndex = target.ZIndex
        end

        return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
      end, speedTween)
    )
  else
    for _, decal in decals do
      local from = decal
      local to = fromToMap[from]

      local decal_tpStart = attr.get(from, "Transparency_Start", legacy_decalST)
      local decal_tpEnd = attr.get(from, "Transparency_End", legacy_decalET)

      if decal_tpStart ~= decal_tpEnd then
        table.insert(
          scope,
          tween.fromParams(
            attr.get(from, "Transparency_Curve", utility.default_bezier),
            duration,
            function(alpha, deltaTime)
              decal.Transparency = utility.lerp(decal_tpStart, decal_tpEnd, alpha)
              return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
            end,
            speedTween
          )
        )
      else
        decal.Transparency = decal_tpStart
      end

      if from.Color3 ~= to.Color3 then
        table.insert(
          scope,
          tween.fromParams(attr.get(from, "Color_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
            local a = Oklab.fromSRGB(from.Color3)
            local b = Oklab.fromSRGB(to.Color3)

            decal.Color3 = Oklab.toSRGB(a:Lerp(b, alpha), true)

            return deltaTime * (attr.getState(ref, "SpeedOverride", currentSpeed))
          end, speedTween)
        )
      end

      local flipbook = flipbooks[from]

      if flipbook then
        local config = {
          ref = from,
          frames = flipbook,
          speedTween = speedTween,
          effectDuration = duration,

          curve = attr.get(from, "Flipbook_Change_Curve", utility.linear_bezier),
          duration = attr.get(from, "Flipbook_Change_Duration", duration),

          getSpeed = function()
            return attr.getState(ref, "SpeedOverride", currentSpeed)
          end,

          setTexture = function(texture)
            decal.Texture = texture
          end,
        }

        local changeDuration = flipbook_common.getChangeDuration(config)

        if changeDuration > longestFlipbookDuration then
          longestFlipbookDuration = changeDuration
        end

        table.insert(
          scope,
          tween.fromParams(config.curve, changeDuration, flipbook_common.createUpdateCallback(config), speedTween)
        )
      end
    end
  end

  tween.timer(
    math.max(duration, longestFlipbookDuration) + legacy_flipbookFadeOffset + destroyDelay,
    function(deltaTime, elapsed)
      local speed = attr.getState(ref, "SpeedOverride", currentSpeed)

      currentSpeed = speed

      return if speed > 0
          or (elapsed > 0 and if speedTween then speedTween.Connected else attr.getState(ref, "SpeedTweening", false))
        then deltaTime * speed
        else nil
    end,
    speedTween,
    scope
  )

  Promise.all(promises):await()

  local env = scope.effects.emitOnFinish(emitOnFinish, realObj, scope.depth + 1)
  env.Finished:await()
end

return mesh
````

## s0385-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/particle.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5c70ebbfd9bb326bee3eb11b892b89e81a7f66423252deb15da63061a0428e5b`.

````lua
local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local particle = {}

function particle.emit(ref: ParticleEmitter, obj: ParticleEmitter, scope: types.scope)
  if ref.Enabled then
    ref.Enabled = false
  end

  local delay = attr.get(ref, "EmitDelay", 0)
  local count = attr.get(ref, "EmitCount", 1)
  local duration = attr.get(ref, "EmitDuration", 0)

  local useDuration = duration > 0

  task.wait(delay)

  if useDuration then
    obj.Enabled = true
  end

  local timeScaleDuration = attr.get(ref, "TimeScale_Duration", 0.1)

  local timeScaleStart = attr.get(ref, "TimeScale_Start", obj.TimeScale, true)
  local timeScaleEnd = attr.get(ref, "TimeScale_End", obj.TimeScale, true)

  local speedTween

  if timeScaleStart ~= timeScaleEnd then
    speedTween = tween.fromParams(
      attr.get(ref, "TimeScale_Curve", utility.default_bezier),
      timeScaleDuration,
      function(alpha, deltaTime)
        local speed = utility.lerp(timeScaleStart, timeScaleEnd, math.clamp(alpha, 0, 1))

        obj.TimeScale = speed

        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  elseif timeScaleStart ~= obj.TimeScale then
    obj.TimeScale = timeScaleStart
  end

  obj:Emit(count)

  if useDuration then
    task.wait(duration)
    obj.Enabled = false
  end

  tween.timer(ref.Lifetime.Max, function(deltaTime, elapsed)
    return if ref.TimeScale > 0 or (elapsed > 0 and speedTween and speedTween.Connected)
      then deltaTime * ref.TimeScale
      else nil
  end, speedTween, scope)
end

return particle
````

## s0386-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/randomizer.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `2765ff0278b0ea84c38bdb631068ae2aae869500a86365fc5a103c35edaf8f2b`.

````lua
local attr = require("../mod/attributes")

local lerp = require("../mod/lerp")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local Bezier = require("../obj/Bezier")

local rng = Random.new()

local randomizer = {}

local function getBezier(params: string): Bezier.Bezier?
  local bezier = tween.bezier_cache[params]

  if not bezier then
    local success, points = pcall(function()
      return utility.deserializePath(params)
    end)

    if not success then
      return nil
    end

    bezier = Bezier.new(points, 0)
    tween.bezier_cache[params] = bezier
  end

  return bezier
end

local function sampleWeighted(bezier: Bezier.Bezier): number
  local t = rng:NextNumber()
  local weight = 1 - bezier:getEase(t).y

  return weight
end

function randomizer.emit(obj: RayValue, scope: types.scope, isAttribute: boolean)
  local target = utility.getTarget(obj)

  if not target then
    return
  end

  local name = obj.Name

  local startValue = attr.get(obj, "_START_VALUE", nil)
  local endValue = attr.get(obj, "_END_VALUE", nil)

  if startValue == nil or endValue == nil then
    return
  end

  local typeName = typeof(startValue)

  if typeName ~= typeof(endValue) then
    return
  end

  local weightCurve = attr.get(obj, "Weight_Curve", utility.linear_bezier)
  local bezier = getBezier(weightCurve)

  if not bezier then
    return
  end

  local originalValue

  if isAttribute then
    originalValue = attr.get(target, name, nil)
  else
    local ok, val = pcall(function()
      return target[name]
    end)

    if not ok then
      return
    end

    originalValue = val
  end

  local lfunc = lerp[typeName] or lerp.Other

  local alpha = sampleWeighted(bezier)
  local newValue = lfunc(startValue, endValue, alpha)

  local resetOnFinish = attr.get(obj, "ResetOnFinish", true)

  if isAttribute then
    attr.set(target, name, newValue)
  else
    target[name] = newValue
  end

  if resetOnFinish then
    -- reset on next frame (after the target effects are emitted)
    task.defer(function()
      if isAttribute then
        attr.set(target, name, originalValue)
      else
        target[name] = originalValue
      end
    end)
  end
end

return randomizer
````

## s0387-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/screen.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3724fe3b758fe1528ce07f0d2545b94b9ba3ce554b49181422c248d0d9a46a6e`.

````lua
local RunService = game:GetService("RunService")

local attr = require("../mod/attributes")
local types = require("../types")
local utility = require("../mod/utility")

local screen = {}

function screen.emit(ref: BasePart, scope: types.scope)
  
  if not ref:GetAttribute("Enabled") then
    return
  end

  local scale = attr.get(ref, "PartScale", vector.one)
  local distance = attr.get(ref, "PartDistance", 1.5)

  local pos = attr.get(ref, "OffsetPosition", vector.zero)
  local rot = attr.get(ref, "OffsetRotation", vector.zero) * utility.DEG_TO_RAD

  local originalCF = ref.CFrame
  local originalSize = ref.Size
  local originalColGroup = ref.CollisionGroup

  ref.CollisionGroup = "ForgeMouseIgnore"

  table.insert(scope, function()
    ref.Size = originalSize
    ref.CFrame = originalCF
    ref.CollisionGroup = originalColGroup ~= "" and originalColGroup or "Default"
  end)

  -- crazy how BindToRenderStep will always run before RenderStepped in studio
  local function frame()
    local camera = workspace.CurrentCamera

    local halfFovRad = math.rad(camera.FieldOfView / 2)
    local height = math.tan(halfFovRad) * distance * 2
    local width = (camera.ViewportSize.X / camera.ViewportSize.Y) * height

    local cf = camera.CFrame * CFrame.new(0, 0, -distance)

    ref.Size = Vector3.new(width, height, ref.Size.Z) * scale
    ref.CFrame = cf * CFrame.new(pos) * CFrame.fromOrientation(rot.x, rot.y, rot.z)
  end

  if not RunService:IsRunning() then
    table.insert(scope, RunService.RenderStepped:Connect(frame))
  else
    local id = utility.getRandomId()

    RunService:BindToRenderStep(id, Enum.RenderPriority.Last.Value + 2 + scope.depth, frame)

    table.insert(scope, function()
      RunService:UnbindFromRenderStep(id)
    end)
  end

  return true
end

return screen
````

## s0388-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/shockwave_debris.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3d56ec9a5f543110dacf430f9a8b737f94dcefef3146ca29ba0e0cec67cfc185`.

````lua
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local Promise = require("../pkg/Promise")
local ObjectCache = require("../obj/ObjectCache")

local rng = Random.new()

local debris = {}
local physicsParts = {}

local part_cache: ObjectCache.ObjectCache?
local physicsStepper: RBXScriptConnection?

function debris.init(cache)
  if physicsStepper then
    return
  end

  part_cache = cache

  if utility.PLUGIN_CONTEXT then
    physicsStepper = RunService.RenderStepped:Connect(function(deltaTime)
      if #physicsParts == 0 then
        return
      end

      workspace:StepPhysics(deltaTime, physicsParts)
    end)
  end
end

function debris.deinit()
  if physicsStepper then
    physicsStepper:Disconnect()
    physicsStepper = nil
  end

  part_cache = nil

  for _, part in physicsParts do
    part:Destroy()
  end

  table.clear(physicsParts)
end

function debris.emit(origin: Attachment, ref: Part, scope: types.scope)
  if not part_cache then
    return
  end

  local params

  local inherit = attr.get(ref, "InheritanceEnabled", true)
  local inheritRadius = attr.get(ref, "InheritanceRadius", 5)

  local rayColGroup = attr.get(origin, "RayCollisionGroup", "Default")

  local rayFilterTag = attr.get(origin, "FilterTag", "")
  local rayFilterType = attr.get(origin, "FilterType", "Exclude")

  local rayIgnoreCanCollide = attr.get(origin, "IgnoreCanCollide", false)

  if inherit then
    local inheritMaxResults = attr.get(ref, "InheritanceMaxResults", 5)

    params = OverlapParams.new()
    params.MaxParts = inheritMaxResults
    params.CollisionGroup = rayColGroup
    params.RespectCanCollide = not rayIgnoreCanCollide
    params.FilterType = Enum.RaycastFilterType[rayFilterType]
    params.FilterDescendantsInstances = CollectionService:GetTagged(rayFilterTag)

    if rayFilterType == "Exclude" then
      params:AddToFilter({ workspace.Terrain })
    end
  end

  local emitDelay = attr.get(ref, "EmitDelay", 0)

  local amount = attr.getRange(ref, "Amount", NumberRange.new(5, 10), NumberRange.new(0, math.huge))
  local lifetime = attr.getRange(ref, "Lifetime", NumberRange.new(2, 3), NumberRange.new(0, math.huge))
  local airtime = attr.getRange(ref, "Airtime", NumberRange.new(0.5, 0.5), NumberRange.new(0, math.huge))

  local linmag = attr.getRange(ref, "LinearMagnitude", NumberRange.new(15, 25))
  local angmag = attr.getRange(ref, "AngularMagnitude", NumberRange.new(5, 15))

  local sizeScaleEnd = attr.get(ref, "SizeScaleEnd", vector.zero)

  local minSize = attr.get(ref, "MinSize", vector.create(2, 1, 2))
  local maxSize = attr.get(ref, "MaxSize", vector.create(3, 2, 3))

  local minDir = attr.get(ref, "MinDirection", -vector.one)
  local maxDir = attr.get(ref, "MaxDirection", vector.one)

  local count = rng:NextInteger(amount.Min, amount.Max)

  local sizeCurve = attr.get(ref, "Size_Curve", utility.default_bezier)
  local tpCurve = attr.get(ref, "Transparency_Curve", utility.default_bezier)

  local tpDuration = attr.get(ref, "Transparency_Duration", 0.5)
  local sizeDuration = attr.get(ref, "Size_Duration", 0.5)

  local tpStart = attr.get(ref, "Transparency_Start", 0)
  local tpEnd = attr.get(ref, "Transparency_End", 1)

  local partData = {}
  local promises = {}

  ref.CanCollide = false

  local originCFrame = utility.getTransformedOriginExtents(origin)
  local originPosition = originCFrame.Position

  if params then
    local parts = workspace:GetPartBoundsInRadius(originPosition, inheritRadius, params)

    for _, p in parts do
      if p.Transparency == 1 then
        continue
      end

      table.insert(partData, p)
    end
  end

  task.wait(emitDelay)

  for _ = 1, count do
    local iref = #partData ~= 0 and partData[rng:NextInteger(1, #partData)]

    local id = utility.getRandomId()

    local part = part_cache:get(id)

    local realPart = part._getReal() :: BasePart

    utility.copyProperties(ref, realPart, utility.COPY_PART_PROPERTIES)
    utility.copyProperties(ref, realPart, utility.COPY_EXTENDED_PART_PROPERTIES)

    if #ref:GetChildren() ~= 0 then
      local clone = ref:Clone()

      for _, child in clone:GetChildren() do
        child.Parent = realPart
      end

      clone:Destroy()
    end

    local emitOnFinish = scope.effects.prepareEmitOnFinish(realPart, scope)
    local emitOnImpact = scope.effects.prepareEmitFolder(realPart, "EmitOnImpact", scope)

    if emitOnImpact and #emitOnImpact:GetChildren() > 0 then
      local conn
      conn = realPart.Touched:Connect(function(hit)
        if
          (not rayIgnoreCanCollide and not hit:CanCollideWith(realPart)) -- ignore parts we can't collide with if they can be ignored
          or hit:IsDescendantOf(workspace.Terrain) -- ignore all debris parts/other effects
          or (rayFilterType == "Exclude" and hit:HasTag(rayFilterTag)) -- ignore all excluded tags
        then
          return
        end

        conn:Disconnect()

        local env = scope.effects.emitFromFolder(emitOnImpact, realPart, scope.depth + 1)
        table.insert(promises, env.Finished)
      end)

      table.insert(scope, function()
        if conn then
          conn:Disconnect()
          conn = nil
        end
      end)
    end

    part.Anchored = false
    part.CanCollide = true

    if part.CollisionGroup == "Default" then
      part.CollisionGroup = "ForgeDebris"
    end

    part.CFrame = CFrame.new(originPosition)

    local size = Vector3.new(
      rng:NextNumber(minSize.X, maxSize.X),
      rng:NextNumber(minSize.Y, maxSize.Y),
      rng:NextNumber(minSize.Z, maxSize.Z)
    )

    part.Size = size

    if iref then
      part.Material = iref.Material
      part.Color = iref.Color
      part.Transparency = iref.Transparency
    else
      part.Transparency = tpStart
    end

    table.insert(scope, function()
      local index = table.find(physicsParts, realPart)

      if index then
        table.remove(physicsParts, index)
      end

      if part_cache then
        part_cache:free(id)
      end
    end)

    table.insert(physicsParts, realPart)

    part.AssemblyLinearVelocity = originCFrame:VectorToWorldSpace(part.AssemblyLinearVelocity)

    local relDir = utility.randomUnitVector(minDir, maxDir)
    local worldDir = originCFrame:VectorToWorldSpace(relDir)

    part:ApplyImpulse(
      part.AssemblyMass
        * utility.getImpulseForce(
          originPosition,
          originPosition + worldDir.Unit * rng:NextNumber(linmag.Min, linmag.Max),
          rng:NextNumber(airtime.Min, airtime.Max)
        )
    )

    part:ApplyAngularImpulse(part.AssemblyMass * rng:NextUnitVector() * rng:NextNumber(angmag.Min, angmag.Max))

    local env = scope.effects.emitNested(realPart, scope.depth + 1)
    table.insert(promises, env.Finished)

    task.delay(rng:NextNumber(lifetime.Min, lifetime.Max), function()
      local startSize = part.Size
      local startTp = part.Transparency

      if startSize ~= size * sizeScaleEnd then
        table.insert(
          scope,
          tween.fromParams(sizeCurve, sizeDuration, function(alpha, deltaTime)
            part.Size = startSize:Lerp(size * sizeScaleEnd, alpha)
            return deltaTime
          end)
        )
      end

      if startTp ~= tpEnd then
        table.insert(
          scope,
          tween.fromParams(tpCurve, tpDuration, function(alpha, deltaTime)
            part.Transparency = utility.lerp(startTp, tpEnd, alpha)
            return deltaTime
          end)
        )
      end

      local env = scope.effects.emitOnFinish(emitOnFinish, realPart, scope.depth + 1)
      table.insert(promises, env.Finished)
    end)
  end

  task.wait(lifetime.Max + math.max(tpDuration, sizeDuration))

  Promise.all(promises):await()
end

return debris
````

## s0389-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/shockwave_line.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9bc21fec4971107efadd0aa21a5710af8a673d0ea068b23158d97bbe81a80212`.

````lua
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local logger = require("../mod/logger")
local utility = require("../mod/utility")

local Bezier = require("../obj/Bezier")
local Promise = require("../pkg/Promise")
local ObjectCache = require("../obj/ObjectCache")

local rng = Random.new()

local line = {}

local part_cache: ObjectCache.ObjectCache?

function line.init(cache)
  part_cache = cache
end

function line.deinit()
  part_cache = nil
end

function line.emit(origin: Attachment, ref: Part, scope: types.scope)
  if not part_cache then
    return
  end

  local raydir = attr.get(origin, "RayDirection", vector.create(0, -50, 0))

  local rayColGroup = attr.get(origin, "RayCollisionGroup", "Default")
  local rayFilterTag = attr.get(origin, "FilterTag", "")
  local rayFilterType = attr.get(origin, "FilterType", "Exclude")

  local rayIgnoreWater = attr.get(origin, "IgnoreWater", true)
  local rayIgnoreCanCollide = attr.get(origin, "IgnoreCanCollide", false)

  local params = RaycastParams.new()
  params.CollisionGroup = rayColGroup
  params.IgnoreWater = rayIgnoreWater
  params.RespectCanCollide = not rayIgnoreCanCollide
  params.FilterType = Enum.RaycastFilterType[rayFilterType]
  params.FilterDescendantsInstances = CollectionService:GetTagged(rayFilterTag)

  if rayFilterType == "Exclude" then
    params:AddToFilter({ workspace.Terrain })
  end

  local emitDelay = attr.get(ref, "EmitDelay", 0)

  local rateStart = attr.get(ref, "Rate_Start", 30)
  local rateEnd = attr.get(ref, "Rate_End", 30)

  local fixedAmount = attr.get(ref, "FixedAmount", 0)

  local scaleStart = attr.get(ref, "Scale_Start", 1)
  local scaleEnd = attr.get(ref, "Scale_End", 1)

  local duration = attr.get(ref, "Duration", 1)
  local direction = attr.get(ref, "Direction", vector.create(0, 0, -1))
  local lineLength = attr.get(ref, "Length", 50)

  local rot = attr.getRange(ref, "Rotation", NumberRange.new(-180, 180))

  local old_partOffset = attr.get(ref, "PartOffset", vector.zero, true)

  local baseOffset = attr.get(ref, "BaseOffset", old_partOffset)
  local offsetStart = attr.get(ref, "Offset_Start", old_partOffset)
  local offsetEnd = attr.get(ref, "Offset_End", old_partOffset)

  local offsetStartDuration = attr.get(ref, "Offset_Start_Duration", 0.5)
  local offsetEndDuration = attr.get(ref, "Offset_End_Duration", 0.5)

  local lifetime = attr.getRange(ref, "Lifetime", NumberRange.new(2, 3), NumberRange.new(0, math.huge))

  local sizeScaleStart = attr.get(ref, "SizeScaleStart", vector.zero)
  local sizeScaleEnd = attr.get(ref, "SizeScaleEnd", vector.zero)

  local minSize = attr.get(ref, "MinSize", vector.create(2, 1, 2))
  local maxSize = attr.get(ref, "MaxSize", vector.create(3, 2, 3))

  local old_sizeCurve = attr.get(ref, "Size_Curve", utility.default_bezier, true)
  local old_sizeDuration = attr.get(ref, "Size_Duration", 0.5, true)

  local sizeStartCurve = attr.get(ref, "Size_Start_Curve", old_sizeCurve)
  local sizeEndCurve = attr.get(ref, "Size_End_Curve", old_sizeCurve)

  local sizeStartDuration = attr.get(ref, "Size_Start_Duration", old_sizeDuration)
  local sizeEndDuration = attr.get(ref, "Size_End_Duration", old_sizeDuration)

  local tpDuration = attr.get(ref, "Transparency_Duration", 0.5)

  local tpStart = attr.get(ref, "Transparency_Start", 0)
  local tpEnd = attr.get(ref, "Transparency_End", 0)

  local sync = attr.get(ref, "SyncPosition", false)

  duration = math.max(duration, 0.001)

  if fixedAmount > 0 then
    local rate = fixedAmount / duration

    rateStart = rate
    rateEnd = rate
  end

  direction = direction.Unit

  if direction ~= direction then
    direction = -Vector3.zAxis
  end

  task.wait(emitDelay)

  local promises = {}

  local start = utility.getTransformedOriginExtents(origin)

  local last = 0
  local total = 0

  local currentRate = rateStart
  local currentScale = scaleStart

  if scaleStart ~= scaleEnd then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Scale_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        currentScale = utility.lerp(scaleStart, scaleEnd, alpha)
        return deltaTime
      end)
    )
  end

  if rateStart ~= rateEnd then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Rate_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        currentRate = utility.lerp(rateStart, rateEnd, alpha)
        return deltaTime
      end)
    )
  end

  local pathCurve = attr.get(ref, "Path_Curve", utility.linear_bezier)

  local ok, points = pcall(function()
    return utility.deserializePath(pathCurve)
  end)

  if not ok then
    logger.error(`failed to decode bezier path data with error: {points}`)
  end

  local bezier = Bezier.new(points, 0)

  table.insert(
    scope,
    tween.fromParams(utility.linear_bezier, duration, function(_, deltaTime)
      last += deltaTime

      local threshold = 1 / currentRate
      local max = duration * currentRate

      if last < threshold or total >= max then
        return deltaTime
      end

      local ticks = last // threshold

      for i = 1, ticks do
        if total >= max then
          continue
        end

        total += 1

        local t = math.clamp(total / max, 0, 1)
        local alpha = 1 - bezier:getEase(t).y

        if sync then
          start = utility.getTransformedOriginExtents(origin)
        end

        local originCFrame = utility.getTransformedOriginExtents(origin)
        local result = workspace:Raycast(
          start.Position + start:VectorToWorldSpace(direction) * lineLength * alpha,
          originCFrame:VectorToWorldSpace(raydir),
          params
        )

        if not result then
          last = 0
          return deltaTime
        end

        local width = rng:NextNumber(minSize.X, maxSize.X)

        local height = rng:NextNumber(minSize.Y, maxSize.Y)
        local length = rng:NextNumber(minSize.Z, maxSize.Z)

        local id = utility.getRandomId()

        local part = part_cache:get(id)

        local realPart = part._getReal()

        utility.copyProperties(ref, realPart, utility.COPY_PART_PROPERTIES)
        utility.copyProperties(ref, realPart, utility.COPY_EXTENDED_PART_PROPERTIES)

        if #ref:GetChildren() ~= 0 then
          local clone = ref:Clone()

          for _, child in clone:GetChildren() do
            child.Parent = realPart
          end

          clone:Destroy()
        end

        local emitOnFinish = scope.effects.prepareEmitOnFinish(realPart, scope)

        table.insert(scope, function()
          if part_cache then
            part_cache:free(id)
          end
        end)

        part.Color = result.Instance.Color
        part.Material = result.Material
        part.Transparency = result.Instance.Transparency

        if part.Transparency == 0 then
          part.Transparency = tpStart
        end

        part.Size = Vector3.zero

        local angle = rng:NextNumber(rot.Min, rot.Max)

        local rx = -math.cos(angle)
        local rz = -math.sin(angle)

        local dir = originCFrame:VectorToWorldSpace(Vector3.new(rx, 0, rz))
        local right = dir:Cross(result.Normal).Unit

        local rotCF = CFrame.fromMatrix(result.Position, right, result.Normal)
          * CFrame.fromOrientation(-math.atan(height / length), 0, 0)

        part.CFrame = CFrame.new(offsetStart) * rotCF

        local sizeTween
        local offsetTween

        local currentOffset = Vector3.zero

        if offsetStart ~= baseOffset then
          offsetTween = tween.fromParams(
            attr.get(ref, "Offset_Start_Curve", utility.default_bezier),
            offsetStartDuration,
            function(alpha, deltaTime)
              currentOffset = offsetStart:Lerp(baseOffset, alpha)
              part.CFrame = CFrame.new(currentOffset) * rotCF
              return deltaTime
            end
          )

          table.insert(scope, offsetTween)
        end

        local size = Vector3.new(width, height, length) * currentScale

        if size * sizeScaleStart ~= size then
          sizeTween = tween.fromParams(sizeStartCurve, sizeStartDuration, function(alpha, deltaTime)
            part.Size = (size * sizeScaleStart):Lerp(size, alpha)
            return deltaTime
          end)

          table.insert(scope, sizeTween)
        else
          part.Size = size * sizeScaleStart
        end

        local env = scope.effects.emitNested(realPart, scope.depth + 1)
        table.insert(promises, env.Finished)

        task.delay(rng:NextNumber(lifetime.Min, lifetime.Max), function()
          if sizeTween then
            sizeTween:Disconnect()
          end

          if offsetTween then
            offsetTween:Disconnect()
          end

          local startSize = part.Size
          local startTp = part.Transparency

          if startSize ~= size * sizeScaleEnd then
            table.insert(
              scope,
              tween.fromParams(sizeEndCurve, sizeEndDuration, function(alpha, deltaTime)
                part.Size = startSize:Lerp(size * sizeScaleEnd, alpha)
                return deltaTime
              end)
            )
          end

          if currentOffset ~= offsetEnd then
            table.insert(
              scope,
              tween.fromParams(
                attr.get(ref, "Offset_End_Curve", utility.default_bezier),
                offsetEndDuration,
                function(alpha, deltaTime)
                  part.CFrame = CFrame.new(currentOffset:Lerp(offsetEnd, alpha)) * rotCF
                  return deltaTime
                end
              )
            )
          end

          if startTp ~= tpEnd then
            table.insert(
              scope,
              tween.fromParams(
                attr.get(ref, "Transparency_Curve", utility.default_bezier),
                tpDuration,
                function(alpha, deltaTime)
                  part.Transparency = utility.lerp(startTp, tpEnd, alpha)
                  return deltaTime
                end
              )
            )
          end

          local env = scope.effects.emitOnFinish(emitOnFinish, realPart, scope.depth + 1)
          table.insert(promises, env.Finished)
        end)
      end

      last %= threshold

      return deltaTime
    end, nil, nil, true, utility.RENDER_PRIORITY + scope.depth)
  )

  task.wait(lifetime.Max + duration + math.max(sizeEndDuration, offsetEndDuration))

  Promise.all(promises):await()
end

return line
````

## s0390-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/shockwave_ring.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0f999ce53aad6bd11f7f6f838b5e064e3be968b6885b4b9422764bacd2cb47dc`.

````lua
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local Promise = require("../pkg/Promise")
local ObjectCache = require("../obj/ObjectCache")

local rng = Random.new()

local ring = {}

local part_cache: ObjectCache.ObjectCache?

function ring.init(cache)
  part_cache = cache
end

function ring.deinit()
  part_cache = nil
end

function ring.emit(origin: Attachment, ref: Part, scope: types.scope)
  if not part_cache then
    return
  end

  local raydir = attr.get(origin, "RayDirection", vector.create(0, -50, 0))

  local rayColGroup = attr.get(origin, "RayCollisionGroup", "Default")
  local rayFilterTag = attr.get(origin, "FilterTag", "")
  local rayFilterType = attr.get(origin, "FilterType", "Exclude")

  local rayIgnoreWater = attr.get(origin, "IgnoreWater", true)
  local rayIgnoreCanCollide = attr.get(origin, "IgnoreCanCollide", false)

  local params = RaycastParams.new()
  params.CollisionGroup = rayColGroup
  params.IgnoreWater = rayIgnoreWater
  params.RespectCanCollide = not rayIgnoreCanCollide
  params.FilterType = Enum.RaycastFilterType[rayFilterType]
  params.FilterDescendantsInstances = CollectionService:GetTagged(rayFilterTag)

  if rayFilterType == "Exclude" then
    params:AddToFilter({ workspace.Terrain })
  end

  local emitDelay = attr.get(ref, "EmitDelay", 0)

  local radius = attr.get(ref, "Radius", 5)
  local segments = attr.get(ref, "Segments", 7)

  local lifetime = attr.getRange(ref, "Lifetime", NumberRange.new(2, 3), NumberRange.new(0, math.huge))

  local old_partOffset = attr.get(ref, "PartOffset", vector.zero, true)

  local baseOffset = attr.get(ref, "BaseOffset", old_partOffset)
  local offsetStart = attr.get(ref, "Offset_Start", old_partOffset)
  local offsetEnd = attr.get(ref, "Offset_End", old_partOffset)

  local offsetStartDuration = attr.get(ref, "Offset_Start_Duration", 0.5)
  local offsetEndDuration = attr.get(ref, "Offset_End_Duration", 0.5)

  local sizeScaleStart = attr.get(ref, "SizeScaleStart", vector.zero)
  local sizeScaleEnd = attr.get(ref, "SizeScaleEnd", vector.zero)

  local minSize = attr.get(ref, "MinSize", vector.create(2, 1, 2))
  local maxSize = attr.get(ref, "MaxSize", vector.create(3, 2, 3))

  local old_sizeCurve = attr.get(ref, "Size_Curve", utility.default_bezier, true)
  local old_sizeDuration = attr.get(ref, "Size_Duration", 0.5, true)

  local sizeStartCurve = attr.get(ref, "Size_Start_Curve", old_sizeCurve)
  local sizeEndCurve = attr.get(ref, "Size_End_Curve", old_sizeCurve)

  local sizeStartDuration = attr.get(ref, "Size_Start_Duration", old_sizeDuration)
  local sizeEndDuration = attr.get(ref, "Size_End_Duration", old_sizeDuration)

  local tpDuration = attr.get(ref, "Transparency_Duration", 0.5)

  local tpStart = attr.get(ref, "Transparency_Start", 0)
  local tpEnd = attr.get(ref, "Transparency_End", 0)

  task.wait(emitDelay)

  local promises = {}
  local originCFrame = utility.getTransformedOriginExtents(origin)

  for i = 0, segments - 1 do
    local angle = i / segments * math.pi * 2

    local x = radius * math.cos(angle)
    local y = radius * math.sin(angle)

    local result =
      workspace:Raycast((originCFrame * CFrame.new(x, 0, y)).Position, originCFrame:VectorToWorldSpace(raydir), params)

    if not result then
      continue
    end

    local width = rng:NextNumber(minSize.X, maxSize.X)

    local height = rng:NextNumber(minSize.Y, maxSize.Y)
    local length = rng:NextNumber(minSize.Z, maxSize.Z)

    local id = utility.getRandomId()

    local part = part_cache:get(id)

    local realPart = part._getReal()

    utility.copyProperties(ref, realPart, utility.COPY_PART_PROPERTIES)
    utility.copyProperties(ref, realPart, utility.COPY_EXTENDED_PART_PROPERTIES)

    if #ref:GetChildren() ~= 0 then
      local clone = ref:Clone()

      for _, child in clone:GetChildren() do
        child.Parent = realPart
      end

      clone:Destroy()
    end

    local emitOnFinish = scope.effects.prepareEmitOnFinish(part, scope)

    table.insert(scope, function()
      if part_cache then
        part_cache:free(id)
      end
    end)

    part.Color = result.Instance.Color
    part.Material = result.Material
    part.Transparency = result.Instance.Transparency

    if part.Transparency == 0 then
      part.Transparency = tpStart
    end

    part.Size = Vector3.zero

    local rx = -math.cos(angle)
    local rz = -math.sin(angle)

    local dir = originCFrame:VectorToWorldSpace(Vector3.new(rx, 0, rz))
    local right = dir:Cross(result.Normal).Unit

    local rotCF = CFrame.fromMatrix(result.Position, right, result.Normal)
      * CFrame.fromOrientation(-math.atan(height / length), 0, 0)

    part.CFrame = CFrame.new(offsetStart) * rotCF

    local sizeTween
    local offsetTween

    local currentOffset = Vector3.zero

    if offsetStart ~= baseOffset then
      offsetTween = tween.fromParams(
        attr.get(ref, "Offset_Start_Curve", utility.default_bezier),
        offsetStartDuration,
        function(alpha, deltaTime)
          currentOffset = offsetStart:Lerp(baseOffset, alpha)
          part.CFrame = CFrame.new(currentOffset) * rotCF
          return deltaTime
        end
      )

      table.insert(scope, sizeTween)
    end

    local size = Vector3.new(width, height, length)

    if size * sizeScaleStart ~= size then
      sizeTween = tween.fromParams(sizeStartCurve, sizeStartDuration, function(alpha, deltaTime)
        part.Size = (size * sizeScaleStart):Lerp(size, alpha)
        return deltaTime
      end)

      table.insert(scope, sizeTween)
    else
      part.Size = size * sizeScaleStart
    end

    local env = scope.effects.emitNested(part, scope.depth + 1)
    table.insert(promises, env.Finished)

    task.delay(rng:NextNumber(lifetime.Min, lifetime.Max), function()
      if sizeTween then
        sizeTween:Disconnect()
      end

      if offsetTween then
        offsetTween:Disconnect()
      end

      local startSize = part.Size
      local startTp = part.Transparency

      if startSize ~= size * sizeScaleEnd then
        table.insert(
          scope,
          tween.fromParams(sizeEndCurve, sizeEndDuration, function(alpha, deltaTime)
            part.Size = startSize:Lerp(size * sizeScaleEnd, alpha)
            return deltaTime
          end)
        )
      end

      if currentOffset ~= offsetEnd then
        table.insert(
          scope,
          tween.fromParams(
            attr.get(ref, "Offset_End_Curve", utility.default_bezier),
            offsetEndDuration,
            function(alpha, deltaTime)
              part.CFrame = CFrame.new(currentOffset:Lerp(offsetEnd, alpha)) * rotCF
              return deltaTime
            end
          )
        )
      end

      if startTp ~= tpEnd then
        table.insert(
          scope,
          tween.fromParams(
            attr.get(ref, "Transparency_Curve", utility.default_bezier),
            tpDuration,
            function(alpha, deltaTime)
              part.Transparency = utility.lerp(startTp, tpEnd, alpha)
              return deltaTime
            end
          )
        )
      end

      local env = scope.effects.emitOnFinish(emitOnFinish, part, scope.depth + 1)
      table.insert(promises, env.Finished)
    end)
  end

  task.wait(lifetime.Max + math.max(sizeEndDuration, offsetEndDuration))

  Promise.all(promises):await()
end

return ring
````

## s0391-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/sound.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c1b79382f7b2e2814d20ccd70f68d33d2fe03eb197223a829ac21ae1ca38e8cf`.

````lua
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")

local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")
local Promise = require("../pkg/Promise")

local rng = Random.new()

local sound = {}

local soundWidget: DockWidgetPluginGui?

local function selectRandomSound(ref: Sound): Sound?
  local poolTag = attr.get(ref, "SoundPoolTag", "")

  if poolTag == "" then
    return ref
  end

  local sounds = CollectionService:GetTagged(poolTag)

  local weights: { number } = {}
  local validSounds: { Sound } = {}

  local totalWeight = 0

  for _, obj in sounds do
    if not obj:IsA("Sound") then
      continue
    end

    table.insert(validSounds, obj)

    local weight = attr.get(obj, "SoundPoolWeight", 1)

    table.insert(weights, weight)
    totalWeight += weight
  end

  if #validSounds == 0 then
    return ref
  end

  if totalWeight > 0 then
    local roll = rng:NextNumber() * totalWeight
    local accumulated = 0

    for i, weight in weights do
      accumulated += weight

      if roll <= accumulated then
        return validSounds[i]
      end
    end
  end

  return validSounds[rng:NextInteger(1, #validSounds)]
end

local function createSoundClone(ref: Sound, sourceSound: Sound, scope: types.scope): (Sound, Part?)
  local clone = sourceSound:Clone()

  for _, tag in clone:GetTags() do
    clone:RemoveTag(tag)
  end

  local parent = ref:FindFirstAncestorWhichIsA("BasePart")

  local partClone

  if utility.PLUGIN_CONTEXT then
    if parent then
      partClone = Instance.new("Part")

      partClone.Name = "SoundEmitter"
      partClone.Anchored = true
      partClone.CanCollide = false
      partClone.CanQuery = false
      partClone.CanTouch = false
      partClone.Transparency = 1
      partClone.Size = Vector3.one
      partClone.CFrame = parent.CFrame
      partClone.Parent = soundWidget

      clone.Parent = partClone

      table.insert(scope, partClone)
    else
      clone.Parent = soundWidget
      table.insert(scope, clone)
    end
  else
    if parent then
      clone.Parent = parent
    else
      clone.Parent = workspace.Terrain
    end

    table.insert(scope, clone)
  end

  return clone, partClone
end

local function playSingleSound(
  ref: Sound,
  src: Sound,
  clone: Sound,
  partClone: Part?,
  scope: types.scope,
  emitDuration: number
): RBXScriptConnection?
  local currentSpeed = clone.PlaybackSpeed

  local volumeEnd = attr.get(src, "Volume_End", clone.Volume)
  local volumeStart = attr.get(src, "Volume_Start", clone.Volume)

  clone.Volume = volumeStart

  if volumeStart ~= volumeEnd then
    local volumeDuration = attr.get(src, "Volume_Duration", clone.TimeLength)

    table.insert(
      scope,
      tween.fromParams(attr.get(src, "Volume_Curve", utility.default_bezier), volumeDuration, function(alpha, deltaTime)
        clone.Volume = utility.lerp(volumeStart, volumeEnd, alpha)
        return deltaTime * currentSpeed
      end)
    )
  else
    clone.Volume = volumeStart
  end

  local speedEnd = attr.get(src, "Speed_End", clone.PlaybackSpeed)
  local speedStart = attr.get(src, "Speed_Start", clone.PlaybackSpeed)

  currentSpeed = speedStart

  local speedTween: RBXScriptConnection? = nil

  if speedStart ~= speedEnd then
    local speedDuration = attr.get(src, "Speed_Duration", clone.TimeLength)

    speedTween = tween.fromParams(
      attr.get(src, "Speed_Curve", utility.default_bezier),
      speedDuration,
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        clone.PlaybackSpeed = currentSpeed
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  else
    clone.PlaybackSpeed = speedStart
  end

  local rolloffEnd = attr.get(src, "RollOff_End", clone.RollOffMinDistance)
  local rolloffStart = attr.get(src, "RollOff_Start", clone.RollOffMinDistance)

  if rolloffStart ~= rolloffEnd then
    local rolloffDuration = attr.get(src, "RollOff_Duration", clone.TimeLength)

    table.insert(
      scope,
      tween.fromParams(
        attr.get(src, "RollOff_Curve", utility.default_bezier),
        rolloffDuration,
        function(alpha, deltaTime)
          clone.RollOffMinDistance = utility.lerp(rolloffStart, rolloffEnd, alpha)
          return deltaTime * currentSpeed
        end,
        speedTween
      )
    )
  end

  if clone.PlayOnRemove and not utility.PLUGIN_CONTEXT then
    clone:Destroy()
  else
    clone:Play()
  end

  if partClone then
    local parent = ref:FindFirstAncestorWhichIsA("BasePart")

    if parent then
      table.insert(
        scope,
        RunService.Heartbeat:Connect(function()
          if partClone.Parent then
            partClone.CFrame = parent.CFrame
          end
        end)
      )
    end
  end

  if emitDuration > 0 then
    task.wait(emitDuration)
    clone:Stop()
  else
    tween.timer(clone.TimeLength, function(deltaTime, elapsed)
      return if clone.PlaybackSpeed > 0 or (elapsed > 0 and speedTween and speedTween.Connected)
        then deltaTime * clone.PlaybackSpeed
        else nil
    end, speedTween, scope)
  end

  return speedTween
end

function sound.init()
  if not utility.PLUGIN_CONTEXT then
    return
  end

  local plugin = script:FindFirstAncestorOfClass("Plugin")

  if not plugin then
    return
  end

  soundWidget = plugin:CreateDockWidgetPluginGui(
    "VFXForgeSoundPlayer",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, true, 200, 100, 100, 50)
  )

  if soundWidget then
    soundWidget.Name = "VFXForgeSoundPlayer"
  end
end

function sound.deinit()
  if soundWidget then
    soundWidget:Destroy()
    soundWidget = nil
  end
end

function sound.emit(ref: Sound, scope: types.scope)
  if ref.Playing then
    ref:Stop()
  end

  local isSource = attr.get(ref, "SoundPoolIsSource", false)
  local inheritPoolAttributes = attr.get(ref, "SoundPoolInheritAttributes", false)

  if inheritPoolAttributes then
    ref = not isSource and selectRandomSound(ref) or ref
  end

  local emitDelay = attr.get(ref, "EmitDelay", 0)
  local emitDuration = attr.get(ref, "EmitDuration", 0)

  local emitCount = attr.get(ref, "EmitCount", 1)
  local emitInterval = attr.getRange(ref, "EmitInterval", NumberRange.new(0, 0))

  local repeatCount = attr.get(ref, "RepeatCount", 1)
  local repeatInterval = attr.getRange(ref, "RepeatInterval", NumberRange.new(0, 0))

  task.wait(emitDelay)

  local promises = {}

  for i = 1, emitCount do
    local sourceSound = inheritPoolAttributes and ref or (not isSource and selectRandomSound(ref) or ref)

    if not sourceSound then
      continue
    end

    local src = if inheritPoolAttributes and sourceSound ~= ref then sourceSound else ref

    for r = 1, repeatCount do
      table.insert(
        promises,
        Promise.new(function(resolve)
          local clone, partClone = createSoundClone(ref, sourceSound, scope)

          playSingleSound(ref, src, clone, partClone, scope, emitDuration)

          if partClone then
            partClone:Destroy()
          else
            clone:Destroy()
          end

          resolve()
        end)
      )

      if r < repeatCount and repeatInterval.Max > 0 then
        task.wait(rng:NextNumber(repeatInterval.Min, repeatInterval.Max))
      end
    end

    if i < emitCount and emitInterval.Max > 0 then
      task.wait(rng:NextNumber(emitInterval.Min, emitInterval.Max))
    end
  end

  Promise.all(promises):await()
end

return sound
````

## s0392-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/spin.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `1a8d56f789d3adc29925beb09f2cfee10b51065dff08f39c4f6e0e31583fb048`.

````lua
local attr = require("../mod/attributes")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local spin = {}

function spin.emit(ref: Model, scope: types.scope)
  if utility.isSpinModelStatic(ref) then
    return
  end

  local rotation = attr.get(ref, "SpinRotation", vector.zero) * utility.DEG_TO_RAD

  local scaleStart = attr.get(ref, "Scale_Start", 1)
  local scaleEnd = attr.get(ref, "Scale_End", 1)

  local emitDelay = attr.get(ref, "EmitDelay", 0)
  local resetDelay = attr.get(ref, "ResetDelay", 0)
  local resetOnFinish = attr.get(ref, "ResetOnFinish", true)

  local sync = attr.get(ref, "SyncPosition", false)
  local duration = attr.get(ref, "SpinDuration", 0.5)

  local speedDuration = attr.get(ref, "SpinSpeed_Duration", 0.1)

  local speedStart = attr.get(ref, "SpinSpeed_Start", 0)
  local speedEnd = attr.get(ref, "SpinSpeed_End", 1)

  local currentSpeed = speedStart

  task.wait(emitDelay)

  local speedTween

  if speedStart ~= speedEnd then
    speedTween = tween.fromParams(
      attr.get(ref, "SpinSpeed_Curve", utility.default_bezier),
      speedDuration,
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  local originalPivot = ref:GetPivot()
  local originalScale = ref:GetScale()

  if scaleStart ~= scaleEnd then
    table.insert(
      scope,
      tween.fromParams(attr.get(ref, "Scale_Curve", utility.default_bezier), duration, function(alpha, deltaTime)
        ref:ScaleTo(utility.lerp(scaleStart, scaleEnd, alpha))
        return deltaTime
      end)
    )
  else
    ref:ScaleTo(scaleStart)
  end

  local parent = ref:FindFirstAncestorOfClass("Attachment") or ref:FindFirstAncestorWhichIsA("BasePart")

  if resetOnFinish then
    table.insert(scope, function()
      ref:PivotTo(parent and utility.getTransformedOriginExtents(parent) or originalPivot)
      ref:ScaleTo(originalScale)
    end)
  end

  rotation *= duration

  tween.timer(duration + resetDelay, function(deltaTime, elapsed)
    local alpha = math.clamp(elapsed / duration, 0, 1)

    local r = rotation * alpha
    local cf = (if parent and sync then utility.getTransformedOriginExtents(parent) else originalPivot)
      * CFrame.fromOrientation(r.x, r.y, r.z)

    ref:PivotTo(cf)

    return if currentSpeed > 0 or (elapsed > 0 and speedTween.Connected) then deltaTime * currentSpeed else nil
  end, speedTween, scope, utility.RENDER_PRIORITY + scope.depth)
end

return spin
````

## s0393-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/effects/tweener.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b8eff7e737121109e087492644b9ace2a95b42aced1355e0aa33a8eaecfd7288`.

````lua
local attr = require("../mod/attributes")
local lerp = require("../mod/lerp")
local tween = require("../mod/tween")
local types = require("../types")
local utility = require("../mod/utility")

local rng = Random.new()

local tweener = {}

function tweener.emit(obj: RayValue, scope: types.scope, isAttribute: boolean)
  local target = utility.getTarget(obj)

  if not target then
    return
  end

  local name = obj.Name

  local emitDelay = attr.get(obj, "EmitDelay", 0)
  local resetOnFinish = attr.get(obj, "ResetOnFinish", true)

  local durationRange = attr.getRange(obj, "Duration", NumberRange.new(1, 1), NumberRange.new(0, math.huge))

  if emitDelay > 0 then
    task.wait(emitDelay)
  end

  local endValue = attr.get(obj, "_END_VALUE", nil)
  local overrideStartValue = attr.get(obj, "_START_VALUE", nil)

  local startValue

  if isAttribute then
    startValue = attr.get(target, name, nil)
  else
    local ok, val = pcall(function()
      return target[name]
    end)

    if not ok then
      return
    end

    startValue = val
  end

  if overrideStartValue then
    startValue = overrideStartValue
  end

  local typeName = typeof(startValue)

  if typeName ~= typeof(endValue) then
    return
  end

  local duration = rng:NextNumber(durationRange.Min, durationRange.Max)

  local speedStart = attr.get(obj, "Speed_Start", 1)
  local speedEnd = attr.get(obj, "Speed_End", 1)

  local currentSpeed = speedStart

  local speedTween

  if speedStart ~= speedEnd then
    speedTween = tween.fromParams(
      attr.get(obj, "Speed_Curve", utility.default_bezier),
      attr.get(obj, "Speed_Duration", 0.1),
      function(alpha, deltaTime)
        currentSpeed = utility.lerp(speedStart, speedEnd, alpha)
        return deltaTime
      end
    )

    table.insert(scope, speedTween)
  end

  local lfunc = lerp[typeName] or lerp.Other

  local animator = if isAttribute
    then function(alpha, deltaTime)
      attr.set(target, name, lfunc(startValue, endValue, alpha))
      return deltaTime * currentSpeed
    end
    else function(alpha, deltaTime)
      target[name] = lfunc(startValue, endValue, alpha)
      return deltaTime * currentSpeed
    end

  table.insert(
    scope,
    tween.fromParams(
      attr.get(obj, "Easing_Curve", utility.linear_bezier),
      duration,
      animator,
      speedTween,
      nil,
      nil,
      utility.RENDER_PRIORITY + scope.depth
    )
  )

  if resetOnFinish then
    table.insert(scope, function()
      if isAttribute then
        attr.set(target, name, startValue)
      else
        target[name] = startValue
      end
    end)
  end

  tween.timer(duration, function(deltaTime, elapsed)
    return if currentSpeed > 0 or (elapsed > 0 and speedTween and speedTween.Connected)
      then deltaTime * currentSpeed
      else nil
  end, speedTween, scope)
end

return tweener
````

## s0394-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/emitters.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `38ccc0981fd840a2080948aa124eeec30e27dde4cecba5a4546c10bbfe1a3955`.

````lua
local Beam = require("./effects/beam")
local Spin = require("./effects/spin")
local Mesh = require("./effects/mesh")
local Sound = require("./effects/sound")
local Bezier = require("./effects/bezier")
local Screen = require("./effects/screen")
local Particle = require("./effects/particle")
local Lightning = require("./effects/lightning")
local CameraShake = require("./effects/camera_shake")
local Tweener = require("./effects/tweener")
local Randomizer = require("./effects/randomizer")
local ShockwaveRing = require("./effects/shockwave_ring")
local ShockwaveLine = require("./effects/shockwave_line")
local ShockwaveDebris = require("./effects/shockwave_debris")

local attr = require("./mod/attributes")
local types = require("./types")
local utility = require("./mod/utility")

local Promise = require("./pkg/Promise")

local emitters = {}

local function processRandomizers(obj: Instance, scope: types.scope)
  local r_prop = obj:QueryDescendants(`> RayValue.{utility.PROPERTY_RANDOMIZER_TAG}`)
  local r_attr = obj:QueryDescendants(`> RayValue.{utility.ATTRIBUTE_RANDOMIZER_TAG}`)

  -- allow emitting the randomizer directly
  if obj:IsA("RayValue") then
    if obj:HasTag(utility.PROPERTY_RANDOMIZER_TAG) then
      table.insert(r_prop, obj)
    elseif obj:HasTag(utility.ATTRIBUTE_RANDOMIZER_TAG) then
      table.insert(r_attr, obj)
    end
  end

  for _, obj in r_prop do
    utility.try(`failed to emit property randomizer with error: %s`, Randomizer.emit, obj, scope, false)
  end

  for _, obj in r_attr do
    utility.try(`failed to emit attribute randomizer with error: %s`, Randomizer.emit, obj, scope, true)
  end
end

function emitters.particle(
  obj: ParticleEmitter,
  scope: types.scope,
  sharedUncMap: { [Instance]: number },
  sharedRefMap: { [Instance]: Instance },
  legacyScale: number
)
  local count = attr.get(obj, "EmitCount", 1, true)
  local duration = attr.get(obj, "EmitDuration", 0, true)

  if count <= 0 and duration <= 0 then
    return
  end

  if not obj:IsDescendantOf(workspace) then
    local parent, ancestor = utility.cloneParticleAncestry(obj, sharedRefMap)

    if not parent then
      return
    end

    local clone = obj:Clone()
    clone.Archivable = false
    clone.Parent = parent

    if not sharedUncMap[ancestor] then
      ancestor.Parent = workspace.Terrain
      sharedUncMap[ancestor] = 1
    else
      sharedUncMap[ancestor] += 1
    end

    table.insert(scope, function()
      sharedUncMap[ancestor] -= 1

      if sharedUncMap[ancestor] <= 0 then
        ancestor:Destroy()
      end
    end)

    utility.try(`failed to emit particle with error: %s`, Particle.emit, obj, clone, scope, legacyScale)
  else
    utility.try(`failed to emit particle with error: %s`, Particle.emit, obj, obj, scope, legacyScale)
  end
end

function emitters.beam(obj: Beam, scope: types.scope, legacyScale: number)
  local att0, att1 = obj.Attachment0, obj.Attachment1

  if not att0 or not att1 then
    return
  end

  local clone = obj:Clone()
  clone.Archivable = false
  clone.Parent = workspace.Terrain

  -- clone attachments for beams with scaled length
  local unscaled = NumberRange.new(1, 1)

  if
    attr.get(obj, "Length_Scale_Start", unscaled, true) ~= unscaled
    or attr.get(obj, "Length_Scale_End", unscaled, true) ~= unscaled
  then
    local a, b = att0:Clone(), att1:Clone()

    table.insert(scope, a)
    table.insert(scope, b)

    a.Name = "_ForgeTempAttachment"
    b.Name = "_ForgeTempAttachment"

    a:AddTag(utility.EMIT_EXCLUDE_TAG)
    b:AddTag(utility.EMIT_EXCLUDE_TAG)

    clone.Attachment0 = a
    clone.Attachment1 = b

    a.Parent = att0.Parent
    b.Parent = att1.Parent
  end

  table.insert(scope, clone)

  utility.try(`failed to emit beam with error: %s`, Beam.emit, obj, clone, scope, legacyScale)
end

function emitters.trail(obj: Trail)
  obj.Enabled = true
end

function emitters.bezier(obj: Instance, scope: types.scope, skipEnabledCheck: boolean?)
  local part = obj:FindFirstChildOfClass("Part")

  if not part then
    return
  end

  if not skipEnabledCheck and obj:GetAttribute("Enabled") then
    obj:SetAttribute("Enabled", false)
  end

  local clone = part:Clone()
  clone.Locked = true

  table.insert(scope, clone)

  utility.try(`failed to emit bezier with error: %s`, Bezier.emit, obj, clone, scope, skipEnabledCheck)
end

function emitters.lightning(obj: Instance, scope: types.scope, skipEnabledCheck: boolean?)
  local part = obj:FindFirstChildOfClass("Part")

  if not part then
    return
  end

  if not skipEnabledCheck and obj:GetAttribute("Enabled") then
    obj:SetAttribute("Enabled", false)
  end

  local clone = part:Clone()
  clone.Locked = true

  table.insert(scope, clone)

  utility.try(`failed to emit lightning with error: %s`, Lightning.emit, obj, clone, scope, skipEnabledCheck)
end

function emitters.mesh(
  obj: Instance,
  scope: types.scope,
  shared_part_cache: any,
  legacyScale: number,
  skipEnabledCheck: boolean?
)
  local start = obj:FindFirstChild("Start")

  if not start then
    return
  end

  if not skipEnabledCheck and obj:GetAttribute("Enabled") then
    obj:SetAttribute("Enabled", false)
  end

  local tasks = {}

  for i = 1, attr.get(obj, "EmitCount", 1) do
    table.insert(
      tasks,
      Promise.new(function(resolve)
        utility.try(
          `failed to emit mesh with error: %s`,
          Mesh.emit,
          obj,
          utility.assembleMeshVFX(start, scope, shared_part_cache),
          scope,
          legacyScale,
          skipEnabledCheck
        )

        resolve()
      end)
    )
  end

  Promise.all(tasks):await()
end

function emitters.spin(obj: Model, scope: types.scope)
  if utility.lock(obj) then
    return
  end

  utility.try(`failed to emit spinning model with error: %s`, Spin.emit, obj, scope)
  utility.unlock(obj)
end

function emitters.camera_shake(obj: RayValue, scope: types.scope)
  utility.try(`failed to emit camera shake with error: %s`, CameraShake.emit, obj, scope)
end

function emitters.property_tweener(obj: RayValue, scope: types.scope)
  if not obj.Parent or utility.lock(obj) then
    return
  end

  utility.try(`failed to emit property tweener with error: %s`, Tweener.emit, obj, scope, false)
  utility.unlock(obj)
end

function emitters.attribute_tweener(obj: RayValue, scope: types.scope)
  if not obj.Parent or utility.lock(obj) then
    return
  end

  utility.try(`failed to emit attribute tweener with error: %s`, Tweener.emit, obj.Parent, obj, scope, true)
  utility.unlock(obj)
end

function emitters.screen(obj: BasePart, scope: types.scope)
  local ok, result = utility.try(`failed to emit screen effect with error: %s`, Screen.emit, obj, scope)

  return if ok then result else false
end

function emitters.shockwave_ring(att: Attachment, obj: Part, scope: types.scope)
  utility.try(`failed to emit shockwave ring with error: %s`, ShockwaveRing.emit, att, obj, scope)
end

function emitters.shockwave_debris(att: Attachment, obj: Part, scope: types.scope)
  utility.try(`failed to emit shockwave debris with error: %s`, ShockwaveDebris.emit, att, obj, scope)
end

function emitters.shockwave_line(att: Attachment, obj: Part, scope: types.scope)
  utility.try(`failed to emit shockwave line with error: %s`, ShockwaveLine.emit, att, obj, scope)
end

function emitters.sound(obj: Sound, scope: types.scope)
  local emitCount = attr.get(obj, "EmitCount", 1, true)

  if emitCount <= 0 then
    return
  end

  utility.try(`failed to emit sound with error: %s`, Sound.emit, obj, scope)
end

-- Dispatch function to determine which emitter to use and call it
function emitters.dispatch(
  obj: any, -- since we don't use IsA(...), we don't get type narrowing
  scope: types.scope,
  sharedUncMap: { [Instance]: number },
  sharedRefMap: { [Instance]: Instance },
  shared_part_cache: any,
  legacyScale: number
)
  local className = obj.ClassName

  processRandomizers(obj, scope)

  if className == "ParticleEmitter" then
    emitters.particle(obj, scope, sharedUncMap, sharedRefMap, legacyScale)
    return
  elseif className == "Beam" then
    emitters.beam(obj, scope, legacyScale)
    return
  elseif className == "Trail" then
    emitters.trail(obj)
    return
  elseif className == "Sound" then
    emitters.sound(obj, scope)
    return
  elseif className == "RayValue" then
    if obj:HasTag(utility.SCREENSHAKE_TAG) then
      emitters.camera_shake(obj, scope)
    elseif obj:HasTag(utility.ATTRIBUTE_TWEENER_TAG) then
      emitters.attribute_tweener(obj, scope)
    elseif obj:HasTag(utility.PROPERTY_RANDOMIZER_TAG) or obj:HasTag(utility.ATTRIBUTE_RANDOMIZER_TAG) then
      -- skip randomizer effects because they have already been emitted
    else
      -- fall back to property tweens for backwards compatibility
      emitters.property_tweener(obj, scope)
    end

    return
  end

  if obj:HasTag(utility.BEZIER_TAG) then
    emitters.bezier(obj, scope)
    return
  end

  if obj:HasTag(utility.LIGHTNING_TAG) then
    emitters.lightning(obj, scope)
    return
  end

  if className == "Model" then
    if utility.isMeshVFX(obj) then
      emitters.mesh(obj, scope, shared_part_cache, legacyScale)
    else
      emitters.spin(obj, scope)
    end

    return
  end

  if className == "Part" then
    local att = utility.findFirstClassWithTag(obj, "Attachment", utility.SHOCKWAVE_TAG)

    if att then
      local name = obj.Parent and obj.Parent.Name or ""

      if name == "Rings" then
        emitters.shockwave_ring(att, obj, scope)
      elseif name == "Debris" then
        emitters.shockwave_debris(att, obj, scope)
      elseif name == "Lines" then
        emitters.shockwave_line(att, obj, scope)
      end
    end
  end
end

-- Registry for enabled effects (effects that emit continuously)
type EnabledEffectConfig = {
  check: (obj: Instance) -> boolean,
  emit: (obj: Instance, scope: types.scope, shared_part_cache: any) -> (),
}

emitters.enabled_registry = {
  mesh = {
    check = function(obj: Instance)
      return utility.isMeshVFX(obj)
    end,
    emit = function(obj: Instance, scope: types.scope, shared_part_cache: any)
      emitters.mesh(obj, scope, shared_part_cache, 1, true)
    end,
  },

  bezier = {
    check = function(obj: Instance)
      return obj:HasTag(utility.BEZIER_TAG)
    end,
    emit = function(obj: Instance, scope: types.scope, shared_part_cache: any)
      emitters.bezier(obj, scope, true)
    end,
  },

  lightning = {
    check = function(obj: Instance)
      return obj:HasTag(utility.LIGHTNING_TAG)
    end,
    emit = function(obj: Instance, scope: types.scope, shared_part_cache: any)
      emitters.lightning(obj, scope, true)
    end,
  },
} :: { [string]: EnabledEffectConfig }

return emitters
````

## s0395-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/attributes.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `50d58aaa421a8ea395ec116aefcafcd4c65c6a84439c538db00c94b349efabd7`.

````lua
local RunService = game:GetService("RunService")

local logger = require("./logger")

local IS_SERVER = RunService:IsServer()
local ATTR_CACHE_ID = "U"

type AttrCache = {
  [number]: {
    [string]: any,
  },
}

type AttrHooks = {
  [Instance]: {
    [string]: { (v: any) -> never },
  },
}

type RuntimeState = {
  [Instance]: {
    [string]: any,
  },
}

local Cache: AttrCache = {}
local Hooks: AttrHooks = {}
local State: RuntimeState = {}

local LastRefId = 0

local attr = {}

function attr.cache(obj: Instance)
  local attributes = obj:GetAttributes()

  if next(attributes) == nil then
    return
  end

  LastRefId += 1

  local id = LastRefId
  local map = {}

  for k, v in attributes do
    if k == ATTR_CACHE_ID then
      continue
    end

    map[k] = v
    obj:SetAttribute(k, nil)
  end

  Cache[id] = map

  obj:SetAttribute(ATTR_CACHE_ID, id)
end

function attr.restore(obj: Instance)
  local id = obj:GetAttribute(ATTR_CACHE_ID)

  local cache = Cache[id]

  if not cache then
    logger.error(`{obj} with cache id '{id}' doesn't have any cached attributes`)
  end

  for k, v in cache do
    obj:SetAttribute(k, v)
  end

  obj:SetAttribute(ATTR_CACHE_ID, nil)
end

function attr.get<T>(obj: Instance, key: string, default: T, soft: boolean?, validate: ((v: unknown) -> T)?): T
  local id = obj:GetAttribute(ATTR_CACHE_ID)

  local cache = Cache[id]
  local value = cache and cache[key]

  if value ~= nil then
    return if validate then validate(value) else if value == nil then default else value
  end

  value = obj:GetAttribute(key)

  if validate then
    value = validate(value)
  elseif value == nil then
    value = default
  end

  if not soft and IS_SERVER then
    obj:SetAttribute(key, value)
  end

  return value
end

function attr.getRange(obj: Instance, key: string, default: NumberRange, clamp: NumberRange?, soft: boolean?)
  return attr.get(obj, key, default, soft, function(v)
    if typeof(v) ~= "NumberRange" then
      return default
    end

    if clamp then
      -- stylua: ignore
      return NumberRange.new(
        math.clamp(v.Min, clamp.Min, clamp.Max),
        math.clamp(v.Max, clamp.Min, clamp.Max)
      )
    end

    return v
  end)
end

function attr.getEnum<T>(obj: Instance, key: string, default: T, enums: { T }, soft: boolean?): T
  return attr.get(obj, key, default, soft, function(v)
    if v == nil or not table.find(enums, v) then
      return default
    end

    return v
  end)
end

function attr.set<T>(obj: Instance, key: string, value: T)
  local id = obj:GetAttribute(ATTR_CACHE_ID)

  local cache = Cache[id]

  if cache then
    cache[key] = value
  else
    obj:SetAttribute(key, value)
  end
end

function attr.isCached(obj: Instance): boolean
  return obj:GetAttribute(ATTR_CACHE_ID) ~= nil
end

function attr.getState<T>(obj: Instance, key: string, default: T): T
  local state = State[obj]
  local value = state and state[key]

  return if value ~= nil then value else default
end

function attr.setState<T>(obj: Instance, key: string, value: T)
  local state = State[obj]

  if not state then
    state = {}
    State[obj] = state
  end

  state[key] = value
end

function attr.clearState(obj: Instance)
  State[obj] = nil
end

function attr.trigger<T>(obj: Instance, key: string, value: T)
  local hooks = Hooks[obj]
  local callbacks = hooks and hooks[key]

  if not callbacks then
    return
  end

  for _, callback in callbacks do
    callback(value)
  end
end

function attr.hook<T>(obj: Instance, key: string, callback: (v: T) -> never)
  local hooks = Hooks[obj]

  if not hooks then
    hooks = {}
    Hooks[obj] = hooks
  end

  local callbacks = hooks[key]

  if not callbacks then
    callbacks = {}
    hooks[key] = callbacks
  end

  table.insert(callbacks, callback)

  local connection

  if not attr.isCached(obj) then
    connection = obj:GetAttributeChangedSignal(key):Connect(function()
      local value = obj:GetAttribute(key)
      callback(value)
    end)
  end

  return function()
    if connection then
      connection:Disconnect()
    end

    local index = table.find(callbacks, callback)

    if index then
      table.remove(callbacks, index)
    end

    if #callbacks == 0 then
      hooks[key] = nil
    end

    if next(hooks) == nil then
      Hooks[obj] = nil
    end
  end
end

return attr
````

## s0396-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/color/Oklab.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `abb9508e06154a9b12fcdb58ac1415e3c0bd197f73e8ebb8a2574d83b80534a1`.

````lua
--[[
MIT License

Copyright (c) 2024 Daniel P H Fox

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

--!strict
--!nolint LocalUnused
--!nolint LocalShadow
local task = nil -- Disable usage of Roblox's task scheduler

--[[
	Provides functions for converting Color3s into Oklab space, for more
	perceptually uniform colour blending.

	See: https://bottosson.github.io/posts/oklab/
]]

local sRGB = require("../color/sRGB")

local Oklab = {}

-- Converts a Color3 in linear RGB space to a Vector3 in Oklab space.
function Oklab.fromLinear(rgb: Color3): Vector3
  local l = rgb.R * 0.4122214708 + rgb.G * 0.5363325363 + rgb.B * 0.0514459929
  local m = rgb.R * 0.2119034982 + rgb.G * 0.6806995451 + rgb.B * 0.1073969566
  local s = rgb.R * 0.0883024619 + rgb.G * 0.2817188376 + rgb.B * 0.6299787005

  local lRoot = l ^ (1 / 3)
  local mRoot = m ^ (1 / 3)
  local sRoot = s ^ (1 / 3)

  return Vector3.new(
    lRoot * 0.2104542553 + mRoot * 0.7936177850 - sRoot * 0.0040720468,
    lRoot * 1.9779984951 - mRoot * 2.4285922050 + sRoot * 0.4505937099,
    lRoot * 0.0259040371 + mRoot * 0.7827717662 - sRoot * 0.8086757660
  )
end

-- Converts a Color3 in sRGB space to a Vector3 in Oklab space.
function Oklab.fromSRGB(srgb: Color3): Vector3
  return Oklab.fromLinear(sRGB.toLinear(srgb))
end

-- Converts a Vector3 in Oklab space to a Color3 in linear RGB space.
-- The Color3 will be clamped by default unless specified otherwise.
function Oklab.toLinear(lab: Vector3, unclamped: boolean?): Color3
  local lRoot = lab.X + lab.Y * 0.3963377774 + lab.Z * 0.2158037573
  local mRoot = lab.X - lab.Y * 0.1055613458 - lab.Z * 0.0638541728
  local sRoot = lab.X - lab.Y * 0.0894841775 - lab.Z * 1.2914855480

  local l = lRoot ^ 3
  local m = mRoot ^ 3
  local s = sRoot ^ 3

  local red = l * 4.0767416621 - m * 3.3077115913 + s * 0.2309699292
  local green = l * -1.2684380046 + m * 2.6097574011 - s * 0.3413193965
  local blue = l * -0.0041960863 - m * 0.7034186147 + s * 1.7076147010

  if not unclamped then
    red = math.clamp(red, 0, 1)
    green = math.clamp(green, 0, 1)
    blue = math.clamp(blue, 0, 1)
  end

  return Color3.new(red, green, blue)
end

-- Converts a Vector3 in Oklab space to a Color3 in sRGB space.
-- The Color3 will be clamped by default unless specified otherwise.
function Oklab.toSRGB(lab: Vector3, unclamped: boolean?): Color3
  return sRGB.fromLinear(Oklab.toLinear(lab, unclamped))
end

return Oklab
````

## s0397-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/color/sRGB.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d4ae6b110a9b0955186cb34f90c3c278b1ed8164dad16da311bcf0fba9db3db5`.

````lua
--[[
MIT License

Copyright (c) 2024 Daniel P H Fox

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

--!strict
--!nolint LocalUnused
--!nolint LocalShadow
local task = nil -- Disable usage of Roblox's task scheduler

--[[
    Provides transformation functions for converting linear RGB values
    into sRGB values.

    RGB color channel transformations are outlined here:
    https://bottosson.github.io/posts/colorwrong/#what-can-we-do%3F
]]

local sRGB = {}

-- Equivalent to f_inv. Takes a linear sRGB channel and returns
-- the sRGB channel
local function transform(channel: number): number
  if channel < 0.04045 then
    return channel / 12.92
  end

  return ((channel + 0.055) / 1.055) ^ 2.4
end

-- Equivalent to f. Takes an sRGB channel and returns
-- the linear sRGB channel
local function inverse(channel: number): number
  if channel < 0.0031308 then
    return 12.92 * channel
  end

  return (1.055 * channel ^ (1 / 2.4)) - 0.055
end

-- Uses a transformation to convert linear RGB into sRGB.
function sRGB.fromLinear(rgb: Color3): Color3
  return Color3.new(inverse(rgb.R), inverse(rgb.G), inverse(rgb.B))
end

-- Converts an sRGB into linear RGB using a
-- (The inverse of sRGB.fromLinear).
function sRGB.toLinear(srgb: Color3): Color3
  return Color3.new(transform(srgb.R), transform(srgb.G), transform(srgb.B))
end

return sRGB
````

## s0398-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/common/bezier.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4078eb9c6e8ac170cfb6b2056a111c661cd0d5ae08fd900f886f1e0f96c870fd`.

````lua
--!nolint LocalShadow
local CollectionService = game:GetService("CollectionService")

local attr = require("../attributes")
local shape = require("../shape")
local tween = require("../tween")
local utility = require("../utility")

local Oklab = require("../color/Oklab")
local Bezier = require("../../obj/Bezier")

local common = {}

common.drawFuncMap = {
  Box = {
    Volume = shape.getPointWithinBox,
    Surface = shape.getPointOnBox,
  },

  Cylinder = {
    Volume = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinCylinder(seed, 0, partial, cframe, size, normal)
    end,

    Surface = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinCylinder(seed, 1, partial, cframe, size, normal)
    end,
  },

  Sphere = {
    Volume = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinSphere(seed, 0, partial, cframe, size, normal)
    end,

    Surface = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinSphere(seed, 1, partial, cframe, size, normal)
    end,
  },

  Disc = {
    Volume = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinDisc(seed, 0, partial, cframe, size, normal)
    end,

    Surface = function(seed, cframe, size, normal, partial)
      return shape.getPointWithinDisc(seed, 1, partial, cframe, size, normal)
    end,
  },
}

function common.getColorAtTime(sequence: ColorSequence, time: number)
  local keypoints = sequence.Keypoints

  if time <= keypoints[1].Time then
    return keypoints[1].Value
  end

  if time >= keypoints[#keypoints].Time then
    return keypoints[#keypoints].Value
  end

  local closestBelow
  local closestAbove

  for i = 1, #keypoints do
    local kp = keypoints[i]
    if kp.Time == time then
      return kp.Value
    elseif kp.Time < time then
      closestBelow = kp
    elseif kp.Time > time then
      closestAbove = kp
      break
    end
  end

  if not closestBelow or not closestAbove then
    return keypoints[1].Value
  end

  local alpha = (time - closestBelow.Time) / (closestAbove.Time - closestBelow.Time)
  return closestBelow.Value:Lerp(closestAbove.Value, alpha)
end

function common.getColorAtTimeOklab(sequence: ColorSequence, time: number)
  local keypoints = sequence.Keypoints

  if time <= keypoints[1].Time then
    return keypoints[1].Value
  end

  if time >= keypoints[#keypoints].Time then
    return keypoints[#keypoints].Value
  end

  local closestBelow
  local closestAbove

  for i = 1, #keypoints do
    local kp = keypoints[i]
    if kp.Time == time then
      return kp.Value
    elseif kp.Time < time then
      closestBelow = kp
    elseif kp.Time > time then
      closestAbove = kp
      break
    end
  end

  if not closestBelow or not closestAbove then
    return keypoints[1].Value
  end

  local alpha = (time - closestBelow.Time) / (closestAbove.Time - closestBelow.Time)

  local labA = Oklab.fromSRGB(closestBelow.Value)
  local labB = Oklab.fromSRGB(closestAbove.Value)

  local blendedLab = labA:Lerp(labB, alpha)

  return Oklab.toSRGB(blendedLab)
end

function common.getColorWithEasingOklab(sequence: ColorSequence, time: number, easingBezier)
  local easedTime = 1 - easingBezier:getEase(math.clamp(time, 0, 1)).y
  return common.getColorAtTimeOklab(sequence, math.clamp(easedTime, 0, 1))
end

export type HitboxConfig = {
  enabled: boolean,
  collisionGroup: string,
  filterTag: string,
  filterType: string,
  ignoreCanCollide: boolean,
}

function common.createHitboxParams(config: HitboxConfig, parent: Instance, root: Attachment?): OverlapParams
  local params = OverlapParams.new()
  params.MaxParts = 1
  params.FilterType = Enum.RaycastFilterType[config.filterType]
  params.CollisionGroup = config.collisionGroup
  params.RespectCanCollide = not config.ignoreCanCollide

  params:AddToFilter(CollectionService:GetTagged(config.filterTag))

  if config.filterType == "Exclude" then
    local ancestorPart = root and root:FindFirstAncestorOfClass("Part")
    params:AddToFilter({ workspace.Terrain, parent, ancestorPart })
  end

  return params
end

export type EmissionConfig = {
  face: "InAndOut" | "Inward" | "Outward",
  spreadAngle: Vector3,
  mirror: boolean,
  mirrorRot: Vector3,
  partial: number,
  emissionDirection: Enum.NormalId,
}

function common.calculateEmissionCFrame(
  originCFrame: CFrame,
  originSize: Vector3,
  config: EmissionConfig,
  drawFunc: ((...any) -> CFrame)?,
  rng: Random,
  endPoint: Attachment?,
  isAttachment: boolean
)
  local cf: CFrame

  if isAttachment then
    cf = originCFrame * CFrame.new(Vector3.zero, Vector3.FromNormalId(config.emissionDirection)).Rotation
  elseif drawFunc then
    cf = drawFunc(nil, originCFrame, originSize, config.emissionDirection, config.partial)
  else
    cf = originCFrame
  end

  local normal = Vector3.FromNormalId(config.emissionDirection)
  local pitchAxis = normal:Cross(originCFrame.LookVector)

  if pitchAxis.Magnitude < 0.001 then
    pitchAxis = normal:Cross(originCFrame.UpVector)
  end

  local spread = CFrame.fromAxisAngle(normal, math.rad(rng:NextNumber(-config.spreadAngle.X, config.spreadAngle.X)))
    * CFrame.fromAxisAngle(pitchAxis, math.rad(rng:NextNumber(-config.spreadAngle.Y, config.spreadAngle.Y)))

  cf *= spread

  if config.face == "Inward" or (config.face == "InAndOut" and rng:NextInteger(0, 1) == 1) then
    cf *= CFrame.fromOrientation(0, math.pi, 0)
  end

  if endPoint and config.mirror and (cf.Position - endPoint.WorldPosition).Unit:Dot(cf.RightVector) >= 0 then
    local rot = config.mirrorRot * utility.DEG_TO_RAD
    cf *= CFrame.fromOrientation(rot.X, rot.Y, rot.Z)
  end

  return cf
end

function common.createBezierWithEndpoint(points: { vector }, cf: CFrame, endPoint: Attachment?, endT1: Attachment?)
  if not endPoint then
    return Bezier.new(points)
  end

  local pts = {}

  for j, pt in points do
    table.insert(
      pts,
      if j == (#points - 1)
        then endT1 and endT1.WorldPosition or endPoint.WorldPosition
        else if j == #points then endPoint.WorldPosition else cf * (pt - points[1])
    )
  end

  return Bezier.new(pts)
end

function common.createPosGetter(
  bezier,
  points: { vector },
  cf: CFrame,
  endPoint: Attachment?,
  useArcSpace: boolean?
): (number) -> Vector3
  return function(alpha: number): Vector3
    local p = if useArcSpace ~= false then bezier:getPositionArcSpace(alpha) else bezier:getPosition(alpha)

    if endPoint then
      return p
    else
      return cf * (p - points[1])
    end
  end
end

function common.readCommonAttributes(ref: Attachment)
  return {
    -- timing
    emitDelay = attr.get(ref, "EmitDelay", 0),
    emitCount = attr.get(ref, "EmitCount", 1),
    emitDuration = attr.get(ref, "EmitDuration", 0),
    destroyDelay = attr.get(ref, "DestroyDelay", 0),
    duration = attr.getRange(ref, "Duration", NumberRange.new(1, 1), NumberRange.new(0, math.huge)),

    -- shape/emission
    shapeType = attr.getEnum(ref, "Shape", "Box", { "Box", "Cylinder", "Sphere", "Disc" }),
    shapeStyle = attr.getEnum(ref, "ShapeStyle", "Volume", { "Volume", "Surface" }),
    emissionDirection = Enum.NormalId[attr.getEnum(
      ref,
      "EmissionDirection",
      "Top",
      { "Top", "Bottom", "Left", "Right", "Front", "Back" }
    )],
    face = attr.getEnum(ref, "ShapeFace", "Outward", { "InAndOut", "Inward", "Outward" }),
    spreadAngle = attr.get(ref, "SpreadAngle", vector.zero),
    partial = attr.get(ref, "ShapePartial", 1),

    -- path
    syncPosition = attr.get(ref, "SyncPosition", false),
    mirror = attr.get(ref, "MirrorPaths", true),
    mirrorRot = attr.get(ref, "MirrorRotation", vector.create(0, 0, 180)),

    -- projectile
    projectileEnabled = attr.get(ref, "ProjectileEnabled", false),
    projectileMatchEnd = attr.get(ref, "MatchEndDirection", false),
    projectileSpeed = attr.get(ref, "ProjectileSpeed", 30),
    projectileLifetime = attr.getRange(ref, "ProjectileLifetime", NumberRange.new(1, 1), NumberRange.new(0, math.huge)),

    -- hitbox
    hitboxEnabled = attr.get(ref, "HitboxEnabled", false),
    hitboxCollisionGroup = attr.get(ref, "HitboxCollisionGroup", "Default"),
    hitboxFilterTag = attr.get(ref, "HitboxFilterTag", ""),
    hitboxFilterType = attr.get(ref, "HitboxFilterType", "Exclude"),
    hitboxIgnoreCanCollide = attr.get(ref, "HitboxIgnoreCanCollide", false),

    -- speed
    speedStart = attr.get(ref, "Speed_Start", 1),
    speedEnd = attr.get(ref, "Speed_End", 1),
  }
end

function common.getCurrentOriginCFrame(parent: Instance, fallback: CFrame)
  if parent:IsA("BasePart") then
    return parent.CFrame
  elseif parent:IsA("Attachment") then
    return parent.WorldCFrame
  end

  return fallback
end

function common.findEndAttachments(ref: Attachment): (Attachment?, Attachment?)
  local endPoint = ref:FindFirstChild("End")
  local endT1 = endPoint and endPoint:FindFirstChild("T1")

  if endPoint and not endPoint:IsA("Attachment") then
    endPoint = nil
  end

  if endT1 and not endT1:IsA("Attachment") then
    endT1 = nil
  end

  return endPoint, endT1
end

function common.validateParent(ref: Attachment): Instance?
  local parent = ref.Parent

  if not parent then
    return nil
  end

  if not parent:IsA("BasePart") and not parent:IsA("Attachment") then
    parent = ref
  end

  return parent
end

function common.getPerpendicularVectors(tangent: Vector3)
  local right = tangent:Cross(Vector3.yAxis)

  if right.Magnitude < 0.001 then
    right = tangent:Cross(Vector3.zAxis)
  end

  right = right.Unit

  local up = tangent:Cross(right).Unit

  return right, up
end

function common.createPropertyTween(
  scope: any,
  ref: Attachment,
  attrName: string,
  tweenDuration: number,
  startVal: number,
  endVal: number,
  setter: (number) -> (),
  getSpeed: () -> number,
  speedTween: any?
)
  if startVal == endVal then
    return
  end

  table.insert(
    scope,
    tween.fromParams(
      attr.get(ref, attrName .. "_Curve", utility.default_bezier),
      tweenDuration,
      function(alpha, deltaTime)
        setter(utility.lerp(startVal, endVal, alpha))
        return deltaTime * getSpeed()
      end,
      speedTween
    )
  )
end

return common
````

## s0399-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/common/flipbook.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5340c1a74c845b1bb35ef56b5c378835f66c46377788e68cfcc46796614f133f`.

````lua
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local common = {}

function common.serialize(ids: { number })
  local buf = buffer.create(#ids * 8)

  for i, id in ids do
    buffer.writef64(buf, (i - 1) * 8, id)
  end

  return buf
end

function common.deserialize(data: string | buffer)
  local buf = typeof(data) == "string" and buffer.fromstring(data) or data
  local count = buffer.len(buf) / 8

  local ids = {}

  for i = 0, count - 1 do
    table.insert(ids, buffer.readf64(buf, i * 8))
  end

  return ids
end

function common.isLocalFlipbook(ref: Instance)
  if not RunService:IsStudio() then
    return false
  end

  for _, tag in CollectionService:GetTags(ref) do
    if tag:match("^_local_flipbook_") then
      return true
    end
  end

  return false
end

function common.getTexturePrefix(ref: Instance)
  return common.isLocalFlipbook(ref) and "rbxtemp://" or "rbxassetid://"
end

function common.getFlipbookData(ref: Instance): { number }?
  if not ref:GetAttribute("FlipbookEnabled") then
    return nil
  end

  local data = ref:GetAttribute("FlipbookTextures")

  if not data then
    return nil
  end

  local frames = common.deserialize(data)

  if #frames == 0 then
    return nil
  end

  return frames
end

export type FlipbookConfig = {
  ref: Instance,
  curve: string,
  speedTween: any?,

  duration: number,
  effectDuration: number,

  frames: { number },

  getSpeed: () -> number,
  setTexture: (texture: string) -> (),
}

function common.getChangeDuration(config: FlipbookConfig)
  local changeDuration = config.duration

  if config.ref:GetAttribute("SyncDuration") then
    changeDuration = config.effectDuration
  end

  return changeDuration
end

function common.createUpdateCallback(config: FlipbookConfig)
  local prefix = common.getTexturePrefix(config.ref)

  return function(alpha, deltaTime)
    local index = math.max(math.round(#config.frames * alpha), 1)
    config.setTexture(`{prefix}{config.frames[index]}`)

    return deltaTime * config.getSpeed()
  end
end

return common
````

## s0400-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/lerp.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5c4fde05ac6e35e1fbc8c387b54ec33d7b2900b82abd3fa1eeadd64b5a37632b`.

````lua
local Oklab = require("./color/Oklab")

local MAX_KEYPOINTS = 20

local lerp = {}

function lerp.number(a: number, b: number, t: number)
  return a + (b - a) * t
end

function lerp.Vector3(a: Vector3, b: Vector3, t: number)
  return a:Lerp(b, t)
end

function lerp.Vector2(a: Vector2, b: Vector2, t: number)
  return a:Lerp(b, t)
end

function lerp.CFrame(a: CFrame, b: CFrame, t: number)
  return a:Lerp(b, t)
end

function lerp.UDim2(a: UDim2, b: UDim2, t: number)
  return a:Lerp(b, t)
end

function lerp.UDim(a: UDim, b: UDim, t: number)
  -- stylua: ignore
  return UDim.new(
    lerp.number(a.Scale, b.Scale, t),
    lerp.number(a.Offset, b.Offset, t)
  )
end

function lerp.NumberRange(a: NumberRange, b: NumberRange, t: number)
  -- stylua: ignore
  return NumberRange.new(
    lerp.number(a.Min, b.Min, t),
    lerp.number(a.Max, b.Max, t)
  )
end

function lerp.Color3(a: Color3, b: Color3, t: number)
  -- stylua: ignore
  return Oklab.toSRGB(
    Oklab.fromSRGB(a):Lerp(Oklab.fromSRGB(b), t)
  )
end

function lerp.PhysicalProperties(a: PhysicalProperties, b: PhysicalProperties, t: number)
  return PhysicalProperties.new(
    lerp.number(a.Density, b.Density, t),
    lerp.number(a.Friction, b.Friction, t),
    lerp.number(a.Elasticity, b.Elasticity, t),
    lerp.number(a.FrictionWeight, b.FrictionWeight, t),
    lerp.number(a.ElasticityWeight, b.ElasticityWeight, t)
  )
end

function lerp.Rect(a: Rect, b: Rect, t: number)
  return Rect.new(a.Min:Lerp(b.Min, t), a.Max:Lerp(b.Max, t))
end

-- credit https://github.com/boatbomber/BoatTween
function lerp.NumberSequence(a: NumberSequence, b: NumberSequence, t: number)
  local keypoints = {}
  local addedTimes = {}

  local keylength = 0

  for _, ap in a.Keypoints do
    local closestAbove, closestBelow

    for _, bp in b.Keypoints do
      if bp.Time == ap.Time then
        closestAbove, closestBelow = bp, bp
        break
      elseif bp.Time < ap.Time and (closestBelow == nil or bp.Time > closestBelow.Time) then
        closestBelow = bp
      elseif bp.Time > ap.Time and (closestAbove == nil or bp.Time < closestAbove.Time) then
        closestAbove = bp
      end
    end

    local bValue, bEnvelope

    if closestAbove == closestBelow then
      bValue, bEnvelope = closestAbove.Value, closestAbove.Envelope
    else
      local p = (ap.Time - closestBelow.Time) / (closestAbove.Time - closestBelow.Time)
      bValue = (closestAbove.Value - closestBelow.Value) * p + closestBelow.Value
      bEnvelope = (closestAbove.Envelope - closestBelow.Envelope) * p + closestBelow.Envelope
    end

    keylength += 1
    keypoints[keylength] = NumberSequenceKeypoint.new(
      ap.Time,
      (bValue - ap.Value) * t + ap.Value,
      (bEnvelope - ap.Envelope) * t + ap.Envelope
    )

    addedTimes[ap.Time] = true
  end

  for _, bp in b.Keypoints do
    if not addedTimes[bp.Time] then
      local closestAbove, closestBelow

      for _, ap in a.Keypoints do
        if ap.Time == bp.Time then
          closestAbove, closestBelow = ap, ap
          break
        elseif ap.Time < bp.Time and (closestBelow == nil or ap.Time > closestBelow.Time) then
          closestBelow = ap
        elseif ap.Time > bp.Time and (closestAbove == nil or ap.Time < closestAbove.Time) then
          closestAbove = ap
        end
      end

      local aValue, aEnvelope

      if closestAbove == closestBelow then
        aValue, aEnvelope = closestAbove.Value, closestAbove.Envelope
      else
        local p = (bp.Time - closestBelow.Time) / (closestAbove.Time - closestBelow.Time)
        aValue = (closestAbove.Value - closestBelow.Value) * p + closestBelow.Value
        aEnvelope = (closestAbove.Envelope - closestBelow.Envelope) * p + closestBelow.Envelope
      end

      keylength += 1
      keypoints[keylength] =
        NumberSequenceKeypoint.new(bp.Time, (bp.Value - aValue) * t + aValue, (bp.Envelope - aEnvelope) * t + aEnvelope)
    end
  end

  table.sort(keypoints, function(a, b)
    return a.Time < b.Time
  end)

  local finalKeypoints

  if #keypoints > MAX_KEYPOINTS then
    finalKeypoints = {}
    local step = (#keypoints - 1) / (MAX_KEYPOINTS - 1)

    for i = 0, MAX_KEYPOINTS - 1 do
      local index = math.floor(i * step + 1)
      table.insert(finalKeypoints, keypoints[index])
    end

    if finalKeypoints[#finalKeypoints].Time < keypoints[#keypoints].Time then
      finalKeypoints[#finalKeypoints] = keypoints[#keypoints]
    end
  else
    finalKeypoints = keypoints
  end

  return NumberSequence.new(finalKeypoints)
end

local function getColorAtTime(sequence: ColorSequence, time: number)
  local keypoints = sequence.Keypoints

  if time <= keypoints[1].Time then
    return keypoints[1].Value
  end

  if time >= keypoints[#keypoints].Time then
    return keypoints[#keypoints].Value
  end

  local closestBelow
  local closestAbove

  for i = 1, #keypoints do
    local kp = keypoints[i]
    if kp.Time == time then
      return kp.Value
    elseif kp.Time < time then
      closestBelow = kp
    elseif kp.Time > time then
      closestAbove = kp
      break
    end
  end

  local alpha = (time - closestBelow.Time) / (closestAbove.Time - closestBelow.Time)

  return closestBelow.Value:Lerp(closestAbove.Value, alpha)
end

function lerp.ColorSequence(a: ColorSequence, b: ColorSequence, t: number)
  local newKeypoints = {}

  for _, bp in ipairs(b.Keypoints) do
    local aValueAtBTime = getColorAtTime(a, bp.Time)

    -- use linear space because color sequences are in linear space anyway
    -- and from my observations, using Oklab results in darker transitions
    -- that do look more natural, but don't create a satisfying result
    local finalColor = aValueAtBTime:Lerp(bp.Value, t)

    table.insert(newKeypoints, ColorSequenceKeypoint.new(bp.Time, finalColor))
  end

  return ColorSequence.new(newKeypoints)
end

function lerp.Other(a: any, b: any, t: number)
  return t < 0.5 and a or b
end

return lerp
````

## s0401-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/logger.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `1c3db92e13cfb416169d83e45a723236b69e0ae36b3636075567184d9d9b17db`.

````lua
local function msg(...: string)
  return `[Forge Emit API]: {table.concat({ ... }, " ")}`
end

local logger = {}

function logger.error(...)
  error(msg(..., "\n"))
end

function logger.warn(...)
  warn(msg(...))
  warn(msg(debug.traceback("stack trace:")))
end

function logger.info(...)
  print(msg(...))
end

return logger
````

## s0402-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/shape.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7f0aec6094c7536c663f5dbf4b6099e4fdd6a7435efa77730c573463da090654`.

````lua
--!native
--!optimize 2
local utility = require("./utility")

local shape = {}

function shape.getSurfaceCFrame(cf: CFrame, n: Vector3, pos: Vector3)
  local up = math.abs(n:Dot(Vector3.yAxis)) > 0.99 and Vector3.zAxis or Vector3.yAxis
  local rot = CFrame.lookAt(Vector3.zero, n, up)
  return cf * CFrame.new(pos) * rot
end

function shape.getPointWithinBox(seed: number, cframe: CFrame, size: Vector3, normal: Enum.NormalId)
  debug.profilebegin("getPointWithinBox")

  local rng = Random.new(seed)

  local half = size / 2

  -- stylua: ignore
  local pos = Vector3.new(
    rng:NextNumber(-1, 1),
    rng:NextNumber(-1, 1),
    rng:NextNumber(-1, 1)
  ) * half

  local cf = shape.getSurfaceCFrame(cframe, Vector3.FromNormalId(normal), pos)

  debug.profileend()

  return cf
end

function shape.getPointOnBox(seed: number, cframe: CFrame, size: Vector3, normal: Enum.NormalId)
  debug.profilebegin("getPointOnBox")

  local rng = Random.new(seed)

  local n = Vector3.FromNormalId(normal)

  local half = size / 2
  local axes = Vector3.one - n:Abs()

  -- stylua: ignore
  local s = Vector3.new(
    rng:NextNumber(-1, 1),
    rng:NextNumber(-1, 1),
    rng:NextNumber(-1, 1)
  ) * half * axes

  local cf = shape.getSurfaceCFrame(cframe, n, s + n * half)

  debug.profileend()

  return cf
end

function shape.getPointWithinCylinder(
  seed: number,
  min_radius: number,
  partial: number,
  cframe: CFrame,
  size: Vector3,
  normal: Enum.NormalId
)
  debug.profilebegin("getPointWithinCylinder")

  local rng = Random.new(seed)

  local r = math.sqrt(rng:NextNumber(min_radius, 1))
  local theta = rng:NextNumber(0, 2 * math.pi)

  if normal == Enum.NormalId.Left or normal == Enum.NormalId.Right then
    cframe *= CFrame.fromOrientation(0, math.pi / 2 * (normal == Enum.NormalId.Right and -1 or 1), 0)
    size = Vector3.new(size.Z, size.Y, size.X)
  elseif normal == Enum.NormalId.Front or normal == Enum.NormalId.Back then
    cframe *= CFrame.fromOrientation(0, math.pi, 0)
  end

  local z = rng:NextNumber()
  local t = 1 - z ^ utility.lerp(0.5, 1, math.sqrt(partial))

  local width = utility.lerp(1, partial, t)

  -- stylua: ignore
  local pos = Vector3.new(
    t * 2 - 1,
    r * math.sin(theta) * width,
    r * math.cos(theta) * width
  ) * size / 2

  -- stylua: ignore
  local pos2 = Vector3.new(
    0,
    math.sin(theta) * width,
    math.cos(theta) * width
  ) * size / 2

  local tangent = Vector3.new(0, math.cos(theta) * width, -math.sin(theta) * width) * size / 2
  local up = tangent.Magnitude > 0.001 and tangent.Unit or cframe.UpVector
  local res = cframe * CFrame.new(pos) * CFrame.lookAt(Vector3.zero, pos2, up)

  debug.profileend()

  return res
end

function shape.getPointWithinSphere(
  seed: number,
  min_radius: number,
  partial: number,
  cframe: CFrame,
  size: Vector3,
  normal: Enum.NormalId
)
  debug.profilebegin("getPointWithinSphere")

  local rng = Random.new(seed)

  local u = rng:NextNumber()
  local v = rng:NextNumber()

  local theta = u * 2 * math.pi
  local phi = math.acos(2 * v - 1) * partial
  local r = rng:NextNumber(min_radius, 1) ^ (1 / 3)

  local sinTheta = math.sin(theta)
  local cosTheta = math.cos(theta)
  local sinPhi = math.sin(phi)
  local cosPhi = math.cos(phi)

  local n = Vector3.FromNormalId(normal)

  if normal == Enum.NormalId.Left or normal == Enum.NormalId.Right then
    size = Vector3.new(size.Z, size.Y, size.X)
  elseif normal == Enum.NormalId.Top or normal == Enum.NormalId.Bottom then
    size = Vector3.new(size.X, size.Z, size.Y)
  end

  local half = size / 2
  local cf = shape.getSurfaceCFrame(cframe, n, Vector3.zero)

  -- stylua: ignore
  local pos = Vector3.new(
    r * sinPhi * cosTheta,
    r * sinPhi * sinTheta,
    r * cosPhi
  ) * half

  local tangent = Vector3.new(-sinPhi * sinTheta, sinPhi * cosTheta, 0) * half

  local up = if tangent.Magnitude > 0.001 then tangent.Unit else Vector3.new(1, 0, 0)
  local res = cf * CFrame.Angles(0, math.pi, 0) * CFrame.new(pos) * CFrame.lookAt(Vector3.zero, pos, up)

  debug.profileend()

  return res
end

function shape.getPointWithinDisc(
  seed: number,
  min_depth: number,
  partial: number,
  cframe: CFrame,
  size: Vector3,
  normal: Enum.NormalId
)
  debug.profilebegin("getPointWithinDisc")

  local rng = Random.new(seed)

  local n = Vector3.FromNormalId(normal)
  local axes = Vector3.one - n:Abs() * min_depth

  local half = size / 2

  local z = rng:NextNumber(min_depth, 1)
  local d = utility.lerp(1, 0.5, partial ^ 4)

  local t = z

  local r = rng:NextNumber(1 - partial, 1) ^ d
  local theta = rng:NextNumber(0, 2 * math.pi)

  -- stylua: ignore
  local s = Vector3.new(
    t * 2 - 1,
    r * math.sin(theta),
    r * math.cos(theta)
  )

  if normal == Enum.NormalId.Bottom or normal == Enum.NormalId.Top then
    s = Vector3.new(s.Z, s.X, s.Y)
  elseif normal == Enum.NormalId.Front or normal == Enum.NormalId.Back then
    s = Vector3.new(s.Y, s.Z, s.X)
  end

  s *= half * axes

  local cf = shape.getSurfaceCFrame(cframe, n, s + n * min_depth * half)

  debug.profileend()

  return cf
end

return shape
````

## s0403-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/tween.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `47825f624e0cefa9fb44b72da97577da3ae02d590419c6bc517d14bfcf808785`.

````lua
local RunService = game:GetService("RunService")

local logger = require("./logger")
local utility = require("./utility")

local Bezier = require("../obj/Bezier")

local tween = {}

tween.bezier_cache = {} :: { [string]: Bezier.Bezier }

function tween.fromParams(
  params: string,
  duration: number,
  animator: (alpha: number, deltaTime: number, elapsed: number) -> number?,
  awaitTween: RBXScriptConnection?,
  onFinish: ((organic: boolean) -> ())?,
  startAtZero: boolean?,
  stepAtPriority: number?
)
  local bezier = tween.bezier_cache[params]

  if not bezier then
    local success, points = pcall(function()
      return utility.deserializePath(params)
    end)

    if not success then
      logger.error(`failed to decode bezier path data with error: {points}`)
    end

    -- use 0 accuracy as it saves performance because there is no need to calculate the length
    bezier = Bezier.new(points, 0)
    tween.bezier_cache[params] = bezier
  end

  local elapsed = 0

  local cleanupStepper

  local function step(deltaTime)
    -- roblox tweens apparently don't start from alpha=0
    if not startAtZero and elapsed == 0 then
      elapsed = math.clamp(elapsed + deltaTime, 0, math.max(duration, 0))
    end

    local t = math.clamp(elapsed / duration, 0, 1)
    local alpha = 1 - bezier:getEase(t).y

    local result = animator(alpha, deltaTime, elapsed)

    if
      (result == nil or (if duration ~= 0 then elapsed >= duration else elapsed > duration))
      and (not awaitTween or not awaitTween.Connected)
    then
      cleanupStepper()

      if onFinish then
        onFinish(true)
      end

      return
    end

    if result then
      elapsed = math.clamp(elapsed + result, 0, math.max(duration, 0.001))
    end
  end

  if not stepAtPriority then
    local connection: RBXScriptConnection
    connection = RunService.RenderStepped:Connect(step)

    cleanupStepper = function()
      connection:Disconnect()
    end

    return connection
  else
    local id = utility.getRandomId()

    RunService:BindToRenderStep(id, stepAtPriority, step)

    local bound = true

    cleanupStepper = function()
      if not bound then
        return
      end

      bound = false

      RunService:UnbindFromRenderStep(id)
    end

    return cleanupStepper
  end
end

function tween.timer(
  duration: number,
  counter: (deltaTime: number, elapsed: number) -> number,
  awaitTween: RBXScriptConnection?,
  scope: {}?,
  stepAtPriority: number?
)
  local main = coroutine.running()

  local elapsed = 0

  local cleanupStepper

  local function step(deltaTime)
    local result = counter(deltaTime, elapsed)

    if
      (result == nil or (if duration ~= 0 then elapsed >= duration else elapsed > duration))
      and (not awaitTween or not awaitTween.Connected)
    then
      cleanupStepper()
      task.spawn(main)
      return
    end

    if result then
      elapsed = math.clamp(elapsed + result, 0, math.max(duration, 0.001))
    end
  end

  if not stepAtPriority then
    local connection = RunService.RenderStepped:Connect(step)

    cleanupStepper = function()
      connection:Disconnect()
    end
  else
    local id = utility.getRandomId()

    RunService:BindToRenderStep(id, stepAtPriority, step)

    local bound = true

    cleanupStepper = function()
      if not bound then
        return
      end

      bound = false

      RunService:UnbindFromRenderStep(id)
    end
  end

  if scope then
    table.insert(scope, cleanupStepper)
  end

  coroutine.yield()
end

return tween
````

## s0404-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/mod/utility.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `1dd95d597d3778d6244cc352b42fce39c9189bdbf9fc2d6bab24cd50d9ef9480`.

````lua
--!native
--!nolint LocalShadow
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")

local attr = require("./attributes")
local logger = require("./logger")

local Promise = require("../pkg/Promise")

local utility = {}

utility.PLUGIN_CONTEXT = script:FindFirstAncestorOfClass("Plugin")
  or (RunService:IsStudio() and not RunService:IsRunning())

utility.SERVER_CONTEXT = RunService:IsServer() or utility.PLUGIN_CONTEXT

utility.DEG_TO_RAD = math.pi / 180

utility.BEZIER_TAG = "BezierParticle"
utility.LIGHTNING_TAG = "LightningBolt"
utility.SHOCKWAVE_TAG = "Shockwave"
utility.SCREENSHAKE_TAG = "CameraShake"

utility.PROPERTY_TWEENER_TAG = "PropertyTweener"
utility.PROPERTY_RANDOMIZER_TAG = "PropertyRandomizer"

utility.ATTRIBUTE_TWEENER_TAG = "AttributeTweener"
utility.ATTRIBUTE_RANDOMIZER_TAG = "AttributeRandomizer"

utility.ENABLED_VFX_TAG = "ConstantVFX"
utility.TEXTURE_LOAD_TAG = "LoadVFXTextures"

utility.CLEANUP_TAG = "__forge__cleanupOnExit"
utility.EMIT_EXCLUDE_TAG = "__forge_excludeFromEmit"

utility.RENDER_PRIORITY = Enum.RenderPriority.Camera.Value + 1

utility.COLLISION_GROUPS = {
  StudioSelectable = {},

  ForgeDebris = {
    ForgeDebris = false,
  },

  ForgeMouseIgnore = {
    StudioSelectable = false,
  },
}

utility.COPY_SPECIALMESH_PROPERTIES = {
  "MeshId",
  "MeshType",
  "Offset",
  "Scale",
  "TextureId",
  "VertexColor",
}

utility.COPY_PART_PROPERTIES = {
  "CastShadow",

  "Color",

  "Material",
  "MaterialVariant",
  "Reflectance",

  "Shape",

  "FrontSurface",
  "BackSurface",
  "LeftSurface",
  "RightSurface",
  "TopSurface",
  "BottomSurface",
}

utility.COPY_EXTENDED_PART_PROPERTIES = {
  "Size",
  "Transparency",

  "CustomPhysicalProperties",

  "CanCollide",
  "CanQuery",
  "CanTouch",

  "CollisionGroup",
}

local LOCKS = setmetatable({} :: { [Instance]: boolean }, { __mode = "k" })

function utility.lock(ref: Instance)
  if LOCKS[ref] then
    return true
  end

  LOCKS[ref] = coroutine.running()

  return false
end

function utility.unlock(ref: Instance, key: thread?)
  local thread = LOCKS[ref]

  if coroutine.running() ~= thread and key ~= thread then
    logger.error("attempt to unlock an instance owned by a different thread")
  end

  LOCKS[ref] = nil
end

function utility.setCollisionGroups(groups)
  local rules = {}

  for name, list in groups do
    PhysicsService:RegisterCollisionGroup(name)

    if not name:match("Studio") or RunService:IsStudio() then
      rules[name] = list
    end
  end

  for name, list in rules do
    for group, collidable in list do
      if group:match("Studio") and not RunService:IsStudio() then
        continue
      end

      PhysicsService:CollisionGroupSetCollidable(name, group, collidable)
    end
  end
end

local last_id = 0

function utility.getRandomId()
  last_id += 1
  return tostring(last_id)
end

function utility.copyProperties(from: Instance, to: Instance, list: { string })
  for _, k in list do
    to[k] = from[k]
  end
end

function utility.lerp(a: number, b: number, t: number)
  return a + (b - a) * t
end

function utility.try<R...>(msg: string, func: (...any) -> R..., ...: any): (boolean, R...)
  local res = { xpcall(func, function(err)
    logger.warn(string.format(msg, err))
  end, ...) }

  return res[1], table.unpack(res, 2)
end

function utility.reboundfn<A>(sec: number, func: (...A) -> never): (...A) -> never
  local lastRunThread

  return function(...)
    if lastRunThread then
      task.cancel(lastRunThread)
    end

    local args = { ... }

    lastRunThread = task.delay(sec, function()
      lastRunThread = nil
      func(table.unpack(args))
    end)
  end
end

function utility.randomUnitVector(min: Vector3, max: Vector3, rng: Random?)
  local rng = rng or Random.new()
  return Vector3.new(rng:NextNumber(min.X, max.X), rng:NextNumber(min.Y, max.Y), rng:NextNumber(min.Z, max.Z))
end

function utility.getImpulseForce(start: Vector3, goal: Vector3, duration: number)
  return (goal - start) / duration + Vector3.new(0, workspace.Gravity * duration * 0.5, 0)
end

function utility.isMeshVFX(obj: Instance)
  return obj
    and obj:IsA("Model")
    and obj:FindFirstChild("Start")
    and (obj :: any).Start:IsA("BasePart")
    and obj:FindFirstChild("End")
    and (obj :: any).End:IsA("BasePart")
end

function utility.isSpinModelStatic(model: Model)
  return attr.get(model, "SpinRotation", vector.zero, true) == vector.zero
    and attr.get(model, "Scale_Start", 1, true) == 1
    and attr.get(model, "Scale_End", 1, true) == 1
    and (attr.get(model, "SyncPosition", false, true) == false)
end

function utility.shouldSkipNested(obj: Instance)
  return obj:IsA("Beam")
    or obj:HasTag(utility.BEZIER_TAG)
    or obj:HasTag(utility.LIGHTNING_TAG)
    or utility.isMeshVFX(obj)
    or (obj:IsA("BasePart") and utility.findFirstClassWithTag(obj, "Attachment", utility.SHOCKWAVE_TAG) ~= nil)
end

function utility.getTarget(obj: Instance): Instance?
  local objectValue = obj:FindFirstChildOfClass("ObjectValue")

  if objectValue and objectValue.Value then
    return objectValue.Value
  end

  local parent = obj.Parent

  if not parent then
    return nil
  end

  while parent:IsA("Folder") do
    parent = parent.Parent

    if not parent then
      return nil
    end
  end

  return parent
end

function utility.createEmitPromise(effects: any, instance: Instance, effectDepth: number, emitFunc: any)
  return Promise.new(function(resolve)
    local scope = {}
    scope.depth = effectDepth
    scope.effects = effects

    emitFunc(scope)

    utility.cleanupScope(scope)

    resolve()
  end)
end

function utility.cleanupScope(scope: { unknown })
  for k, v in scope do
    -- Skip scope metadata fields
    if k == "depth" or k == "effects" then
      continue
    end

    local t = typeof(v)

    if t == "Instance" then
      v:Destroy()
    elseif t == "RBXScriptConnection" then
      v:Disconnect()
    elseif t == "thread" then
      if coroutine.status(v) ~= "dead" then
        task.cancel(v)
      end
    elseif t == "function" then
      task.spawn(v)
    elseif t == "table" then
      utility.cleanupScope(v)
    end
  end

  table.clear(scope)
end

function utility.protectParent(scope: { unknown }, parent: Instance)
  table.insert(
    scope,
    parent.AncestryChanged:Connect(function(_, new)
      if parent.Parent == workspace.Terrain then
        return
      end

      parent.Parent = workspace.Terrain
    end)
  )
end

function utility.findFirstClassWithTag(obj: Instance?, class: string, tag: string)
  if not obj or obj.Parent == game then
    return
  end

  if obj.ClassName == class and obj:HasTag(tag) then
    return obj
  else
    return utility.findFirstClassWithTag(obj.Parent, class, tag)
  end
end

function utility.cloneParticleAncestry(
  particle: ParticleEmitter,
  map: { [Instance?]: Instance }
): (Instance?, Instance?)
  if not particle:FindFirstAncestorWhichIsA("BasePart") and not particle:FindFirstAncestorOfClass("Attachment") then
    return
  end

  local function findAncestor(obj: Instance?)
    if not obj then
      return
    end

    local ancestor = obj

    if obj.Parent and (obj.Parent:IsA("BasePart") or obj.Parent:IsA("Attachment")) then
      ancestor = findAncestor(obj.Parent)
    end

    return ancestor
  end

  local function recurse(obj: Instance?)
    if not obj then
      return
    end

    local created = map[obj]

    if created then
      return created, if obj == particle then map[obj.Parent] else map[findAncestor(obj.Parent)] or map[obj]
    end

    local clone = Instance.fromExisting(obj)
    clone.Archivable = false

    if clone:IsA("BasePart") then
      clone.Locked = true
    end

    local ancestor = clone

    if map then
      map[obj] = clone
    end

    if obj.Parent and (obj.Parent:IsA("BasePart") or obj.Parent:IsA("Attachment")) then
      local parent, pa = recurse(obj.Parent)

      if pa then
        ancestor = pa
      end

      if parent then
        clone.Parent = parent
      end
    end

    return clone, ancestor
  end

  return recurse(particle.Parent)
end

function utility.getTransformedOriginExtents(parent: Instance)
  local originCFrame, originSize = CFrame.identity, vector.zero

  if parent:IsA("BasePart") then
    originSize = parent.Size
    originCFrame = parent.CFrame
  elseif parent:IsA("Attachment") then
    originCFrame = parent.WorldCFrame

    local newParent = parent.Parent

    -- step 1: find the full origin cframe by walking up the tree, and processing the upmost attachment
    local positionScale = attr.get(parent, "PositionScale", vector.zero, true)

    if newParent then
      if newParent:IsA("BasePart") and positionScale ~= vector.zero then
        local offset = (newParent.Size / 2) * positionScale
        originCFrame = originCFrame + offset
      end
    end

    -- step 2: apply rotation on final origin cframe
    local overrideWorldRotation = attr.get(parent, "OverrideWorldRotation", false, true)
    local worldRotation = attr.get(parent, "WorldRotation", vector.zero, true)

    if overrideWorldRotation then
      local rotRad = worldRotation * utility.DEG_TO_RAD
      local position = originCFrame.Position

      originCFrame = CFrame.new(position) * CFrame.fromOrientation(rotRad.X, rotRad.Y, rotRad.Z)
    end
  end

  return originCFrame, originSize
end

function utility.getMeshDecals(ref: Model, start: BasePart)
  local legacy_isFlipbook = attr.get(ref, "Flipbook", false, true)

  local decals = {}
  local flipbooks = {}
  local fromToMap = {}

  local function filter(list: { Instance }): { Decal }
    local filtered = {}

    for _, v in list do
      if v:IsA("Decal") then
        table.insert(filtered, v)
      end
    end

    return filtered
  end

  if legacy_isFlipbook then
    decals = filter(start:GetChildren())
  else
    local originalEnd = ref:FindFirstChild("End")
    local originalStart = ref:FindFirstChild("Start")

    if originalEnd then
      for _, v in start:GetChildren() do
        if not v:IsA("Decal") then
          continue
        end

        local from = v

        local to = originalEnd:FindFirstChild(v.Name)

        if not to or not to:IsA("Decal") then
          continue
        end

        table.insert(decals, v)

        fromToMap[from] = to

        if not v:GetAttribute("FlipbookEnabled") then
          table.insert(decals, v)
        else
          flipbooks[v] = utility.deserializeFlipbook(v:GetAttribute("FlipbookTextures"))
        end
      end

      for _, v in originalStart:GetChildren() do
        if not v:IsA("Decal") then
          continue
        end

        -- convert children decals to flipbooks
        local children = v:GetChildren()

        do
          local offset = 0

          for i = 1, #children do
            i -= offset

            local obj = children[i]

            if not obj:IsA("Decal") then
              table.remove(children, i)
              offset += 1
            end
          end
        end

        if #children ~= 0 then
          local function idx(str: string)
            return tonumber(str:match("%d+")) or 0
          end

          table.sort(children, function(a, b)
            return idx(a.Name) < idx(b.Name)
          end)

          local ids = {}

          for _, obj in children do
            table.insert(ids, idx(obj.Texture))
            obj:Destroy()
          end

          local buf = utility.serializeFlipbook(ids)

          v:SetAttribute("FlipbookEnabled", true)
          v:SetAttribute("FlipbookTextures", buffer.tostring(buf))
        end
      end
    end
  end

  return decals, flipbooks, fromToMap
end

function utility.assembleMeshVFX(start: BasePart, scope: { any }, shared_part_cache: any)
  local id = utility.getRandomId()

  if start:IsA("Part") then
    local objAbstr = shared_part_cache:get(id)
    objAbstr.CFrame = start.CFrame

    local obj = objAbstr._getReal()

    utility.copyProperties(start, obj, utility.COPY_PART_PROPERTIES)
    utility.copyProperties(start, obj, utility.COPY_EXTENDED_PART_PROPERTIES)

    local clone = start:Clone()

    for _, child in clone:GetChildren() do
      child.Parent = obj
    end

    clone:Destroy()

    table.insert(scope, function()
      shared_part_cache:free(id)
    end)

    return objAbstr
  else
    local clone = start:Clone()
    clone.Archivable = false
    clone.Locked = true
    clone.Parent = workspace.Terrain

    clone:AddTag(utility.CLEANUP_TAG)

    table.insert(scope, clone)

    return clone
  end
end

function utility.getBezierPoints(root: Attachment, metadata: boolean?)
  local objs = root:GetChildren()

  table.sort(objs, function(a, b)
    return tonumber(a.Name) < tonumber(b.Name)
  end)

  local points: { vector } = {}
  local attachments: { Attachment } = {}
  local attachmentToPointMap: { [Attachment]: vector } = {}

  local function vec(p: Attachment)
    local w = root.WorldCFrame:PointToObjectSpace(p.WorldPosition)
    local pos = vector.create(w.X, w.Y, w.Z)

    table.insert(points, pos)

    if metadata then
      attachmentToPointMap[p] = pos
      table.insert(attachments, p)
    end

    return pos
  end

  for i, p in objs do
    local t0 = p:FindFirstChild("T0")
    local t1 = p:FindFirstChild("T1")

    if i == 1 then
      vec(p)
    end

    -- left
    if i ~= 1 then
      if t1 then
        vec(t1)
      else
        vec(p)
      end
    end

    if i ~= 1 and i ~= #objs then
      vec(p)
    end

    -- right
    if i ~= #objs then
      if t0 then
        vec(t0)
      else
        vec(p)
      end
    end

    if i == #objs then
      vec(p)
    end
  end

  return points, attachments, attachmentToPointMap
end

function utility.scaleNumberSequence(
  seq: NumberSequence,
  scale: number | (value: number, envelope: number) -> (number, number)
)
  if scale == 1 then
    return seq
  end

  local scaled = {}

  for _, keypoint in seq.Keypoints do
    local value, envelope

    if typeof(scale) == "function" then
      value, envelope = scale(keypoint.Value, keypoint.Envelope)
    else
      value, envelope = keypoint.Value * scale, keypoint.Envelope * scale
    end

    table.insert(scaled, NumberSequenceKeypoint.new(keypoint.Time, value, envelope))
  end

  return NumberSequence.new(scaled)
end

function utility.serializePath(points: { Path2DControlPoint })
  local buf = buffer.create(#points * 4 * 6)

  local offset = 0

  for i, p in points do
    local px = p.Position.X.Scale
    local py = p.Position.Y.Scale

    if i ~= 1 then
      buffer.writef32(buf, offset, px + p.LeftTangent.X.Scale)
      buffer.writef32(buf, offset + 4, py + p.LeftTangent.Y.Scale)

      offset += 8
    end

    buffer.writef32(buf, offset, px)
    buffer.writef32(buf, offset + 4, py)

    offset += 8

    if i ~= #points then
      buffer.writef32(buf, offset, px + p.RightTangent.X.Scale)
      buffer.writef32(buf, offset + 4, py + p.RightTangent.Y.Scale)

      offset += 8
    end
  end

  return buf
end

function utility.deserializePath(data: string | buffer)
  local buf = typeof(data) == "string" and buffer.fromstring(data) or data
  local count = buffer.len(buf) / 24

  local points = {}

  for i = 0, count - 1 do
    local offset = i * 4 * 6

    local px = buffer.readf32(buf, offset)
    local py = buffer.readf32(buf, offset + 4)

    table.insert(points, vector.create(px, py))

    if i ~= count - 1 then
      local t1x = buffer.readf32(buf, offset + 8)
      local t1y = buffer.readf32(buf, offset + 12)

      local t2x = buffer.readf32(buf, offset + 16)
      local t2y = buffer.readf32(buf, offset + 20)

      table.insert(points, vector.create(t1x, t1y))
      table.insert(points, vector.create(t2x, t2y))
    end
  end

  return points
end

local flipbook_common = require("./common/flipbook")

utility.serializeFlipbook = flipbook_common.serialize
utility.deserializeFlipbook = flipbook_common.deserialize

-- out cubic
utility.default_bezier = buffer.tostring(utility.serializePath({
  Path2DControlPoint.new(UDim2.fromScale(0, 1), UDim2.new(), UDim2.fromScale(0.215, -0.61)),
  Path2DControlPoint.new(UDim2.fromScale(1, 0), UDim2.fromScale(-0.645, 0), UDim2.new()),
}))

-- linear
utility.linear_bezier = buffer.tostring(utility.serializePath({
  Path2DControlPoint.new(UDim2.fromScale(0, 1)),
  Path2DControlPoint.new(UDim2.fromScale(1, 0)),
}))

return utility
````

## s0405-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/obj/Bezier.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `63e5e11cc7ca2ece79d54faf472c67345add450074b3c8b31db5540e2c7100bf`.

````lua
--!native
--!nocheck
--!optimize 2
type n = vector | number

local EASE_LUT_SIZE = 64

local NEWTON_MIN_TOL = 0.001
local NEWTON_MAX_ITER = 5

local function cubicBezier(p0: n, p1: n, p2: n, p3: n, t: n): n
  -- stylua: ignore
  return (1-t)^3*p0+3*(1-t)^2*t*p1+3*(1-t)*t^2*p2+t^3*p3
end

local function cubicBezierDerivative(p0: n, p1: n, p2: n, p3: n, t: n): n
  -- stylua: ignore
  return 3*(1-t)^2*(p1-p0)+6*(1-t)*t*(p2-p1)+3*t^2*(p3-p2)
end

local bezier = {}
bezier.__index = bezier

export type Bezier = typeof(bezier) & {
  points: { vector },
  cumulative_lengths: { number },
  ease_lut: { vector }?,

  length: number,
  accuracy: number,
  point_count: number,
}

function bezier.new(points: { vector }, samplingAccuracy: number?)
  local self = setmetatable({}, bezier)

  self.points = points
  self.accuracy = samplingAccuracy or 20

  self.point_count = 0
  self.cumulative_lengths = {}

  self:_recalculate()

  return self
end

function bezier.setPoints(self: Bezier, points: { vector })
  self.points = points
  self.ease_lut = nil

  self:_recalculate()
end

function bezier.getSegmentPoints(self: Bezier, index: number)
  if index < 1 or index > self.point_count - 1 then
    if index <= 0 then
      return vector.zero, vector.zero, vector.zero, vector.zero
    end

    error("attempt to get a non-existent segment at index " .. index)
  end

  local offset = (index - 1) * 4 - math.max(index - 2, 0)
  local start = math.max(offset, 1)

  local p0 = self.points[start]
  local p1 = self.points[start + 1]
  local p2 = self.points[start + 2]
  local p3 = self.points[start + 3]

  return p0, p1, p2, p3
end

function bezier.forSample(self: Bezier, size: number, callback: (pos: vector, i: number) -> ())
  local amount = self.length // size

  if amount == 0 then
    return
  end

  for i = 0, amount do
    local t = i / amount
    callback(self:getPositionArcSpace(t), i)
  end
end

function bezier.getPosition(self: Bezier, t: number)
  local i, u = self:getSegmentIndex(t)
  local p0, p1, p2, p3 = self:getSegmentPoints(i)

  return cubicBezier(p0, p1, p2, p3, u)
end

function bezier.getSegmentIndex(self: Bezier, t: number)
  t = math.clamp(t, 0, 1)

  local m = self.point_count - 1
  local s = t * m

  local i = math.min(math.floor(s) + 1, m)
  local u = s - math.floor(s)

  if t == 1 then
    u = 1
  end

  return i, u
end

-- only works with beziers whose input is the X axis
function bezier.getEasedSegmentIndex(self: Bezier, t: number)
  local i = self.point_count - 1
  local u = 1

  for j = 1, i do
    local p0, _, _, p3 = self:getSegmentPoints(j)

    local start = p0.x
    local stop = p3.x

    if t >= start and t < stop then
      i = j
      u = (t - start) / (stop - start)

      break
    end
  end

  return i, u
end

function bezier._getEaseRaw(self: Bezier, t: number)
  local i, s = self:getEasedSegmentIndex(t)
  local p0, p1, p2, p3 = self:getSegmentPoints(i)

  for i = 1, NEWTON_MAX_ITER do
    local x = cubicBezier(p0.x, p1.x, p2.x, p3.x, s)
    local dx = cubicBezierDerivative(p0.x, p1.x, p2.x, p3.x, s)

    if dx == 0 then
      break
    end

    local ds = (x - t) / dx
    s = s - ds

    if s < 0 then
      s = 0
    elseif s > 1 then
      s = 1
    end

    if math.abs(ds) < NEWTON_MIN_TOL then
      break
    end
  end

  return cubicBezier(p0, p1, p2, p3, s)
end

function bezier._buildEaseLUT(self: Bezier)
  local lut = table.create(EASE_LUT_SIZE + 1)

  for i = 0, EASE_LUT_SIZE do
    local t = i / EASE_LUT_SIZE
    lut[i] = self:_getEaseRaw(t)
  end

  self.ease_lut = lut
end

function bezier.getEase(self: Bezier, t: number)
  local lut = self.ease_lut

  if not lut then
    self:_buildEaseLUT()
    lut = self.ease_lut
  end

  t = math.clamp(t, 0, 1)

  local idx = t * EASE_LUT_SIZE

  local lo = math.floor(idx)
  local hi = math.min(lo + 1, EASE_LUT_SIZE)

  local frac = idx - lo

  local loVal = lut[lo]
  local hiVal = lut[hi]

  if not loVal or not hiVal then
    return self:_getEaseRaw(t)
  end

  return loVal:Lerp(hiVal, frac)
end

function bezier.getPositionArcSpace(self: Bezier, t: number)
  if self.length <= 0 then
    return self.points[1] or vector.zero
  end

  t = math.clamp(t, 0, 1)

  local targetLength = t * self.cumulative_lengths[self.accuracy + 1]
  local low, high, index = 1, self.accuracy + 1, nil

  while low < high do
    index = low + (high - low) // 2

    if self.cumulative_lengths[index] < targetLength then
      low = index + 1
    else
      high = index
    end
  end

  if self.cumulative_lengths[index] > targetLength and index > 1 then
    index -= 1
  end

  local lengthBefore = self.cumulative_lengths[index]

  if lengthBefore == targetLength then
    return self:getPosition((index - 1) / self.accuracy)
  else
    return self:getPosition(
      ((index - 1) + (targetLength - lengthBefore) / (self.cumulative_lengths[index + 1] - lengthBefore))
        / self.accuracy
    )
  end
end

function bezier._recalculate(self: Bezier)
  table.clear(self.cumulative_lengths)
  table.insert(self.cumulative_lengths, 0)

  local count = math.ceil(#self.points / 3)

  self.point_count = count

  local total = 0

  local prev: vector

  for j = 1, self.accuracy do
    local p = self:getPosition(j / self.accuracy)

    if not prev then
      prev = self:getPosition(0)
    end

    total += vector.magnitude(p - prev)
    prev = p

    table.insert(self.cumulative_lengths, total)
  end

  self.length = total

  for i, len in self.cumulative_lengths do
    self.cumulative_lengths[i] = len / total
  end
end

return bezier
````

## s0406-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/obj/ObjectCache.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0aca01177b596c2562d59a4dd4a243cd8f87ddb7196256e3c2b36b4edb63c1b4`.

````lua
local utility = require("../mod/utility")

local RECYCLE_INTERVAL = 15

local cache = {}
cache.__index = cache

type item = {
  key: any,
  value: Instance,

  added: number,
  dependents: number,
}

type params = {
  size: number?,
  excess_lifetime: number?,
  on_free: ((item) -> ())?,
}

export type ObjectCache = typeof(cache) & {
  ref: Instance,
  parent: Instance?,

  params: params,

  amount: number,
  restore_amount: number,

  part_mode: boolean,

  item_map: { [any]: item },
  unused: { item },

  scope: { any },
}

local function reconcile(a, b)
  for k, v in b do
    if a[k] == nil then
      a[k] = v
    end
  end

  return a
end

local moveParts: { BasePart } = table.create(10_000)
local movePartCFrames: { CFrame } = table.create(10_000)

local partUpdateScheduled = false

local bulkPartMoveThread = coroutine.create(function()
  while true do
    workspace:BulkMoveTo(moveParts, movePartCFrames, Enum.BulkMoveMode.FireCFrameChanged)

    table.clear(moveParts)
    table.clear(movePartCFrames)

    partUpdateScheduled = false

    coroutine.yield()
  end
end)

function cache.new(ref: Instance, parent: Instance?, params: params?)
  local self = setmetatable({}, cache)

  self.ref = ref
  self.parent = parent

  self.amount = 0
  self.restore_amount = 0

  self.params = reconcile(params or {}, {
    size = 100,
    excess_lifetime = 30,
  })

  self.scope = { ref, parent }
  self.unused = table.create(self.params.size)
  self.item_map = {}

  self.part_mode = ref:IsA("BasePart")

  for _ = 1, self.params.size do
    self:_add()
  end

  table.insert(
    self.scope,
    task.spawn(function()
      while task.wait(RECYCLE_INTERVAL) do
        if self.restore_amount > 0 then
          for _ = 1, self.restore_amount do
            self:_add()
            self.restore_amount -= 1
          end
        end

        if self.amount <= self.params.size then
          continue
        end

        local offset = 0

        for i = 1, #self.unused do
          if self.amount <= self.params.size then
            break
          end

          i -= offset

          local item = self.unused[i]

          if item.dependents ~= 0 or (os.clock() - item.added) > self.params.excess_lifetime then
            continue
          end

          item:destroy()

          table.remove(self.unused, i)

          self.item_map[item.key] = nil
          self.amount -= 1

          offset += 1
        end
      end
    end)
  )

  return self
end

function cache._add(self: ObjectCache, key: any?, excess: boolean?)
  local obj = self.ref:Clone()
  obj.Archivable = false
  obj.Parent = self.parent

  local item = {
    key = key,
    value = obj,

    added = os.clock(),
    dependents = 1,
  }

  local ignoreDestroy = false

  function item:destroy()
    ignoreDestroy = true
    obj:Destroy()
  end

  self.amount += 1

  obj.Destroying:Connect(function()
    if ignoreDestroy then
      return
    end

    local index = table.find(self.unused, item)

    if index then
      table.remove(self.unused, index)
    end

    if item.key then
      self.item_map[item.key] = nil
    end

    self.amount -= 1
    self.restore_amount += 1
  end)

  if key then
    self.item_map[key] = item
  end

  if not excess then
    table.insert(self.unused, item)
  end

  return item
end

function cache.has(self: ObjectCache, key: any)
  return if self.item_map[key] then true else false
end

function cache.peek(self: ObjectCache, key: any)
  return self.item_map[key]
end

function cache.get(self: ObjectCache, key: any)
  if self:has(key) then
    local item = self:peek(key)

    if item then
      item.dependents += 1
    end

    return item.value
  end

  local item = table.remove(self.unused)

  if item then
    item.key = key
    item.added = os.clock()

    self.item_map[key] = item
  else
    item = self:_add(key, true)
  end

  if self.part_mode then
    local meta = {}

    function meta:__newindex(key, value)
      if key == "CFrame" then
        table.insert(moveParts, item.value)
        table.insert(movePartCFrames, value)

        if not partUpdateScheduled then
          partUpdateScheduled = true
          task.defer(bulkPartMoveThread)
        end
      else
        item.value[key] = value
      end
    end

    function meta:__index(key)
      local v = item.value[key]

      if typeof(v) == "function" then
        return function(_, ...)
          return v(item.value, ...)
        end
      else
        return v
      end
    end

    return setmetatable({
      _getReal = function()
        return item.value
      end,
    }, meta)
  else
    return item.value
  end
end

function cache.free(self: ObjectCache, key: any)
  local item = self.item_map[key]

  if not item then
    return
  end

  item.dependents = math.max(item.dependents - 1, 0)

  if item.dependents == 0 then
    item.added = os.clock()

    if self.params.on_free then
      task.spawn(self.params.on_free, item)
    end

    table.insert(self.unused, item)
  end
end

function cache.destroy(self: ObjectCache)
  utility.cleanupScope(self.scope)

  for _, item in self.item_map do
    item.value:Destroy()
  end

  table.clear(self.unused)
  table.clear(self.item_map)
end

return cache
````
