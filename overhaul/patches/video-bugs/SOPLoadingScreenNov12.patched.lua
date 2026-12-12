-- SOPLoadingScreenNov12.client.lua (Stormbreak intro) - PATCHED Dec 12 2026 by Fo for the video-bug pass.
-- Change: orientationAllowed() now returns true only when the ForceLandscape switch exists AND is true,
-- matching the patched SOPForceLandscape: with no switch the game rotates with the device (Sensor) instead
-- of locking landscape. Everything else is untouched from snapshot v1405.
--!optimize 0
-- Stormbreak: early on-device join UI. The screen is never a global asset download gate.
local RF = script.Parent
local switch = RF:FindFirstChild("LoadingNov12") or RF:WaitForChild("LoadingNov12", 2)
if not (switch and switch:IsA("BoolValue") and switch.Value) then return end
local player = game:GetService("Players").LocalPlayer
if not player then return end
local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
if not pg then return end
local run, RS = game:GetService("RunService"), game:GetService("ReplicatedStorage")
local touch = game:GetService("UserInputService").TouchEnabled
local BLACK = Color3.fromRGB(0, 0, 0)
local FULL = UDim2.fromScale(1, 1)
local CAP, PORTRAIT_ESCAPE, INTRO, MIN_ART, FAST_TAP, EXIT = 12.65, 1.5, 1.15, 3.40, 3.40, .64
-- Left-to-right wave reveals PILLARS, then a full 2.25-second readable hold before exit.
local PRIORITY = Enum.RenderPriority.Camera.Value
local PRE, SHOW = "SOPJoinRestoreCam", "SOPJoinCurtain"
local finished, roots, held = false, {}, {}
local start, nextChat = os.clock(), 0
local wantWide, startFrames, nativeCut = false, 0, false
local layers, matte, shade, stamp, word, tide, veil, glow, tap, markParts
local reduced, painted, artOpen, age, artSkipped = false, false, false, 0, false
local layoutChanged, viewport, stableFor, baseTide, driftW, driftH, artworkUsable, preparing
local slideAt, phase, exitAge, exitSpeed, slideCamera, lastCam, lastSubject, lastViewport = false, "stay", 0, 0, false, nil, nil, nil
local frames, startValid, addedCamera, exitLocked, lastGuiSize = 0, nil, nil, nil, nil
local frameSignal, sizeSignal, hasBinds
local topInk,letterClip,letterInk,titleCanvas,waveCanvas,foamCanvas
local canvasW,canvasH,lockedScale,wordW,wordH,foamParts,lastFoamTick=nil,nil,nil,nil,nil,{},-1
local revealParts,lastReveal={},-1
local function make(class, name, parent)
 local el = Instance.new(class)
 el.Name = name
 if parent then el.Parent = parent end
 return el
end
local function motionDisabled()
 return player:GetAttribute("ReducedMotion") == true or player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true
end
local function orientationAllowed()
 -- PATCHED Dec 12 (owner: "I want it to rotate for real"): the intro forces landscape only when
 -- the ForceLandscape switch exists AND is true; with no switch the game rotates with the device.
 local f = RS:FindFirstChild("ForceLandscape")
 return f and f:IsA("BoolValue") and f.Value == true
end
pcall(function()
 if touch and orientationAllowed() then pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor; wantWide = true end
end)
local function flag(name,value) pcall(function() player:SetAttribute(name,value) end) end
local function holdChat()
 pcall(function()
  local svc=game:GetService("TextChatService")
  for _, name in ipairs({"ChatWindowConfiguration","ChatInputBarConfiguration"}) do
   local conf=svc:FindFirstChildOfClass(name)
   if conf and not held[name] and conf.Enabled then held[name]=conf;conf.Enabled=false end
  end
 end)
end
local function undoCamera()
 local a=addedCamera; addedCamera=nil
 if not a then return end
 pcall(function()
  if a.cam.CameraType == Enum.CameraType.Custom and a.cam.CameraSubject == a.subject and a.cam.CFrame == a.written then a.cam.CFrame=a.base end
 end)
end
local function finish()
 if finished then return end
 finished=true
 undoCamera()
 if hasBinds then pcall(function() run:UnbindFromRenderStep(PRE);run:UnbindFromRenderStep(SHOW) end) end
 if frameSignal then pcall(function() frameSignal:Disconnect() end) end
 if sizeSignal then pcall(function() sizeSignal:Disconnect() end) end
 if word and not word.Parent then pcall(function() word:Destroy() end) end
 if tide and not tide.Parent then pcall(function() tide:Destroy() end) end
 for i=#roots,1,-1 do pcall(function() roots[i]:Destroy() end) end
 for _,cn in pairs(held) do pcall(function() if cn.Parent then cn.Enabled=true end end) end
 flag("SOPLoading",false); flag("SOPLoadingDone",true)
end
local function screen(name,order)
 local s=make("ScreenGui",name,nil)
 table.insert(roots,s)
 s.DisplayOrder=order; s.ResetOnSpawn=false; s.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 s.IgnoreGuiInset=true; s.ScreenInsets=Enum.ScreenInsets.None; s.ClipToDeviceSafeArea=false
 s.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
 return s
end
local function frame(name,parent,size,pos,gray)
 local f=make("Frame",name,nil)
 f.Size=size;f.Position=pos;f.BorderSizePixel=0
 f.BackgroundColor3=gray or BLACK; f.BackgroundTransparency=gray and 0 or 1
 if parent then f.Parent=parent end
 return f
end
local solid=function(name,parent,sz,pos,clr) return frame(name,parent,UDim2.fromScale(sz[1],sz[2]),UDim2.fromScale(pos[1],pos[2]),clr) end
local function layer(name,order)
 local s=screen(name,order)
 return s,frame(name.."Mount",s,FULL,UDim2.fromScale(0,0),nil)
end
local function artData()
 return {115,43,{{16,51,77},{26,145,176},{107,233,225},{222,139,48},{255,214,116}}, {
  {92,1,8,17,1,1},{21,21,6,22,1,1},{101,20,10,13,1,1},{29,36,32,4,1,1},{13,2,7,17,1,1},{2,22,5,20,1,1},{81,30,14,7,1,1},{47,22,5,20,1,1},{31,22,5,20,1,1},{82,21,13,6,1,1},{63,33,15,5,1,1},{70,0,4,18,1,1},
  {38,8,12,6,1,1},{38,1,12,6,1,1},{80,6,7,10,1,1},{99,35,11,6,1,1},{67,23,8,8,1,1},{32,1,4,14,1,1},{23,1,4,14,1,1},{12,22,4,14,1,1},{56,8,5,11,1,1},{24,13,10,5,1,1},{1,31,13,6,1,1},{74,38,12,3,1,1},
  {106,29,7,10,1,1},{91,23,6,11,1,1},{68,1,14,3,1,1},{53,2,5,6,1,1},{60,3,5,6,1,1},{85,2,5,6,1,1},{81,27,6,12,1,1},{2,22,14,5,1,1},{92,12,12,6,1,1},{11,2,17,4,1,1},{10,13,11,6,1,1},{91,37,6,4,1,1},
  {37,11,5,7,1,1},{61,37,5,5,1,1},{58,19,7,3,1,1},{92,1,10,10,1,1},{29,36,15,6,1,1},{46,1,4,17,1,1},{65,27,6,11,1,1},{18,37,10,5,1,1},{100,22,13,6,1,1},{72,27,5,11,1,1},{20,21,9,6,1,1},{45,36,13,6,1,1},
  {86,1,20,2,1,1},{67,13,8,4,1,1},{78,1,4,8,1,1},{62,1,5,4,1,1},{10,5,10,5,1,1},{55,8,7,7,1,1},{55,34,6,6,1,1},{12,23,5,11,1,1},{13,10,9,7,1,1},{46,27,6,15,1,1},{46,2,5,9,1,1},{32,1,5,9,1,1},
  {69,0,7,6,1,1},{31,7,4,10,1,1},{75,34,4,8,1,1},{0,37,7,4,1,1},{52,1,5,4,1,1},{63,17,2,7,1,1},{55,22,4,2,1,1},{39,35,13,5,1,1},{68,22,7,9,1,1},{106,30,8,7,1,1},{69,7,5,11,1,1},{79,6,9,6,1,1},
  {31,22,6,7,1,1},{63,31,4,10,1,1},{38,1,5,14,1,1},{92,1,12,5,1,1},{59,6,4,7,1,1},{2,30,16,1,1,1},{60,17,2,7,1,1},{99,25,12,4,1,1},{23,1,5,9,1,1},{98,37,14,3,1,1},{91,25,7,5,1,1},{11,9,10,3,1,1},
  {55,17,1,7,1,1},{101,20,12,8,1,1},{21,21,7,10,1,1},{20,34,7,9,1,1},{30,32,6,10,1,1},{100,22,14,4,1,1},{81,21,14,4,1,1},{70,0,5,10,1,1},{81,6,4,11,1,1},{20,23,10,4,1,1},{12,26,6,5,1,1},{90,35,6,4,1,1},
  {46,23,7,2,1,1},{46,16,6,2,1,1},{100,22,11,10,1,1},{82,21,6,16,1,1},{2,22,6,15,1,1},{62,34,17,4,1,1},{67,24,9,7,1,1},{91,13,13,3,1,1},{9,16,12,3,1,1},{84,5,5,5,1,1},{54,8,10,2,1,1},{45,36,15,5,1,1},
  {11,2,11,5,1,1},{19,37,9,6,1,1},{92,1,13,4,1,1},{72,31,6,7,1,1},{45,8,5,8,1,1},{68,13,7,5,1,1},{100,23,15,2,1,1},{13,12,14,2,1,1},{77,1,5,5,1,1},{83,6,2,12,1,1},{75,38,6,4,1,1},{19,23,11,2,1,1},
  {86,1,5,4,1,1},{61,2,5,4,1,1},{91,39,7,2,1,1},{41,33,1,9,1,1},{22,1,1,1,1,1},{51,1,1,1,1,1},{105,3,1,1,1,1},{82,5,1,1,1,1},{87,12,1,1,1,1},{50,15,1,1,1,1},{61,15,1,1,1,1},{56,19,1,1,1,1},
  {46,22,1,1,1,1},{59,22,1,1,1,1},{66,26,1,1,1,1},{28,27,1,1,1,1},{64,30,1,1,1,1},{56,33,1,1,1,1},{45,34,1,1,1,1},{1,41,1,1,1,1},{31,22,4,18,2,2},{82,21,4,17,2,2},{22,21,3,20,2,2},{63,33,15,4,2,2},
  {2,22,4,15,2,2},{101,20,12,5,2,2},{47,22,3,18,2,2},{45,36,13,4,2,2},{100,35,10,4,2,2},{12,23,4,10,2,2},{82,21,13,4,2,2},{81,31,12,4,2,2},{30,36,12,4,2,2},{102,28,8,4,2,2},{72,23,3,14,2,2},{2,22,13,4,2,2},
  {2,30,12,4,2,2},{92,23,4,8,2,2},{65,27,4,10,2,2},{68,22,6,5,2,2},{109,30,4,6,2,2},{19,37,8,4,2,2},{91,34,4,5,2,2},{21,21,7,4,2,2},{100,22,3,8,2,2},{74,36,5,4,2,2},{1,34,4,6,2,2},{21,27,5,7,2,2},
  {47,22,4,12,2,2},{62,34,3,6,2,2},{56,34,3,5,2,2},{81,30,4,9,2,2},{46,29,4,11,2,2},{12,23,5,7,2,2},{72,27,4,10,2,2},{31,22,5,6,2,2},{67,24,3,6,2,2},{40,35,3,4,2,2},{82,21,5,9,2,2},{90,30,3,8,2,2},
  {63,31,3,7,2,2},{2,22,5,12,2,2},{20,35,5,6,2,2},{109,29,3,8,2,2},{92,24,5,4,2,2},{91,28,4,4,2,2},{72,30,5,7,2,2},{30,33,5,7,2,2},{99,36,11,3,2,2},{71,23,4,7,2,2},{18,38,9,3,2,2},{99,26,4,3,2,2},
  {22,21,4,13,2,2},{89,31,4,6,2,2},{20,23,8,2,2,2},{91,37,5,2,2,2},{0,38,5,2,2,2},{61,38,4,2,2,2},{56,34,4,2,2,2},{40,35,4,2,2,2},{46,22,6,1,2,2},{113,22,1,1,2,2},{28,23,1,1,2,2},{81,23,1,1,2,2},
  {19,24,1,1,2,2},{103,25,1,1,2,2},{66,26,1,1,2,2},{64,30,1,1,2,2},{108,32,1,1,2,2},{21,34,1,1,2,2},{44,35,1,1,2,2},{96,38,1,1,2,2},{29,39,1,1,2,2},{101,20,12,2,3,3},{2,22,13,1,3,3},{21,21,7,2,3,3},
  {46,22,6,1,3,3},{68,22,6,1,3,3},{82,21,13,2,3,3},{100,22,14,1,3,3},{20,23,9,1,3,3},{68,23,7,1,3,3},{81,23,15,1,3,3},{19,24,9,1,3,3},{82,24,15,1,3,3},{100,23,13,2,3,3},{2,23,15,3,3,3},{67,24,8,2,3,3},
  {100,25,4,1,3,3},{22,25,3,2,3,3},{66,26,9,1,3,3},{31,22,5,6,3,3},{92,25,5,3,3,3},{99,26,4,2,3,3},{47,23,4,6,3,3},{99,28,11,1,3,3},{2,26,5,4,3,3},{12,26,5,4,3,3},{65,27,5,3,3,3},{71,27,5,3,3,3},
  {82,25,5,5,3,3},{91,28,5,2,3,3},{100,29,12,1,3,3},{2,30,14,1,3,3},{64,30,5,1,3,3},{72,30,5,1,3,3},{81,30,5,1,3,3},{90,30,6,1,3,3},{21,27,4,5,3,3},{81,31,8,1,3,3},{102,30,5,2,3,3},{2,31,6,2,3,3},
  {31,28,4,5,3,3},{46,29,5,4,3,3},{63,31,6,2,3,3},{30,33,1,2,3,3},{19,37,8,1,3,3},{92,2,5,14,4,2},{70,0,3,17,4,2},{24,1,3,16,4,2},{38,1,3,15,4,2},{55,8,6,7,4,2},{32,1,3,13,4,2},{12,2,9,4,4,2},
  {38,1,11,4,4,2},{11,13,8,4,4,2},{79,2,3,10,4,2},{13,7,6,5,4,2},{93,1,11,3,4,2},{81,9,4,7,4,2},{92,12,11,4,4,2},{45,8,3,8,4,2},{53,2,4,6,4,2},{86,1,3,7,4,2},{58,19,7,3,4,2},{92,6,9,5,4,2},
  {60,3,4,5,4,2},{67,13,7,4,4,2},{24,14,8,3,4,2},{18,9,3,7,4,2},{47,2,3,7,4,2},{55,17,7,2,4,2},{85,3,2,9,4,2},{38,9,10,3,4,2},{69,0,6,4,4,2},{11,3,3,7,4,2},{78,1,3,8,4,2},{32,1,4,9,4,2},
  {23,6,4,9,4,2},{62,1,3,4,4,2},{59,6,3,7,4,2},{70,0,4,10,4,2},{31,10,3,5,4,2},{63,17,2,6,4,2},{69,8,4,9,4,2},{52,1,4,2,4,2},{38,1,4,11,4,2},{56,8,4,8,4,2},{54,8,9,2,4,2},{43,8,6,3,4,2},
  {68,1,8,2,4,2},{86,1,4,4,4,2},{77,1,4,4,4,2},{45,12,4,4,4,2},{37,12,4,4,4,2},{84,6,2,7,4,2},{55,17,1,6,4,2},{80,9,5,6,4,2},{10,14,9,3,4,2},{23,1,4,3,4,2},{10,6,4,3,4,2},{55,22,4,1,4,2},
  {55,6,3,9,4,2},{92,13,12,2,4,2},{93,1,6,4,4,2},{44,8,4,6,4,2},{11,3,11,2,4,2},{92,6,10,2,4,2},{67,13,8,2,4,2},{45,14,5,2,4,2},{32,1,5,2,4,2},{83,8,5,1,4,2},{65,1,1,1,4,2},{76,1,1,1,4,2},
  {90,1,1,1,4,2},{104,1,1,1,4,2},{61,2,1,1,4,2},{68,3,1,1,4,2},{46,7,1,1,4,2},{97,11,1,1,4,2},{21,12,1,1,4,2},{27,13,1,1,4,2},{30,13,1,1,4,2},{50,15,1,1,4,2},{9,16,1,1,4,2},{60,22,1,1,4,2},
  {38,1,11,4,5,3},{32,1,4,9,5,3},{12,2,9,4,5,3},{92,2,5,7,5,3},{24,1,3,10,5,3},{78,2,4,7,5,3},{93,1,11,3,5,3},{70,0,3,8,5,3},{54,2,3,8,5,3},{11,7,8,3,5,3},{86,1,3,7,5,3},{60,3,4,5,5,3},
  {38,1,3,10,5,3},{47,2,3,7,5,3},{55,17,7,2,5,3},{92,6,9,3,5,3},{69,0,6,4,5,3},{53,1,3,7,5,3},{85,3,3,6,5,3},{62,1,3,4,5,3},{77,1,4,4,5,3},{67,13,7,1,5,3},{58,19,7,1,5,3},{92,2,3,9,5,3},
  {11,3,3,7,5,3},{59,6,4,3,5,3},{69,8,3,2,5,3},{23,6,4,5,5,3},{38,1,4,8,5,3},{68,1,8,2,5,3},{86,1,4,4,5,3},{43,8,7,1,5,3},{63,17,2,3,5,3},{79,9,4,1,5,3},{84,6,4,3,5,3},{54,6,4,3,5,3},
  {23,1,4,3,5,3},{10,6,4,3,5,3},{55,17,1,5,5,3},{93,1,6,4,5,3},{11,3,11,2,5,3},{92,6,10,2,5,3},{13,2,1,10,5,3},{11,9,10,1,5,3},{32,1,5,2,5,3},{52,1,4,2,5,3},{65,1,1,1,5,3},{76,1,1,1,5,3},
  {90,1,1,1,5,3},{104,1,1,1,5,3},{61,2,1,1,5,3},{68,3,1,1,5,3},{46,7,1,1,5,3},{58,8,1,1,5,3},{83,8,1,1,5,3}
 }}, {88,33,{{11,29,43},{20,70,94},{42,163,170},{139,231,213},{227,184,107}}, {
  {17,26,56,6,1,1},{53,23,28,5,1,1},{66,6,15,5,1,1},{58,13,7,19,1,1},{23,23,14,9,1,1},{5,30,18,3,1,1},{62,9,8,4,1,1},{11,28,67,2,1,1},{19,25,28,7,1,1},{77,21,5,6,1,1},{55,21,13,11,1,1},{78,9,6,3,1,1},
  {60,11,6,6,1,1},{49,25,27,6,1,1},{69,5,7,6,1,1},{79,20,4,4,1,1},{56,19,10,13,1,1},{81,10,4,3,1,1},{23,24,19,8,1,1},{14,27,65,2,1,1},{65,7,7,5,1,1},{83,12,3,2,1,1},{73,2,2,2,1,1},{57,16,8,16,1,1},
  {2,31,71,1,1,1},{61,10,7,4,1,1},{71,4,3,7,1,1},{83,6,3,1,1,1},{64,8,18,3,1,1},{85,9,2,1,1,1},{83,16,2,1,1,1},{80,16,2,1,1,1},{77,3,2,1,1,1},{68,3,2,1,1,1},{74,1,1,1,1,1},{85,3,1,1,1,1},
  {77,4,1,1,1,1},{84,7,1,1,1,1},{85,14,1,1,1,1},{81,19,1,1,1,1},{66,20,1,1,1,1},{68,22,1,1,1,1},{70,22,1,1,1,1},{76,22,1,1,1,1},{52,24,1,1,1,1},{10,29,1,1,1,1},{73,3,2,1,2,2},{77,3,2,1,2,2},
  {71,4,3,1,2,2},{77,4,1,1,2,2},{73,6,1,1,2,2},{83,6,3,1,2,2},{70,7,8,1,2,2},{84,7,1,1,2,2},{69,8,12,1,2,2},{66,9,17,1,2,2},{85,9,2,1,2,2},{65,10,20,1,2,2},{64,11,8,1,2,2},{78,11,7,1,2,2},
  {64,12,6,1,2,2},{81,12,4,1,2,2},{62,13,6,1,2,2},{83,13,3,1,2,2},{62,14,4,1,2,2},{61,15,5,2,2,2},{83,16,2,1,2,2},{60,17,5,2,2,2},{59,19,6,1,2,2},{81,19,1,1,2,2},{59,20,7,1,2,2},{79,20,3,1,2,2},
  {58,21,9,1,2,2},{78,21,3,1,2,2},{58,22,10,1,2,2},{70,22,1,1,2,2},{77,22,4,1,2,2},{23,23,8,1,2,2},{57,23,12,1,2,2},{72,23,8,1,2,2},{26,24,7,1,2,2},{56,24,17,1,2,2},{77,24,3,1,2,2},{19,25,17,1,2,2},
  {55,25,24,1,2,2},{17,26,22,1,2,2},{54,26,25,1,2,2},{14,27,9,1,2,2},{31,27,13,1,2,2},{51,27,27,1,2,2},{11,28,7,1,2,2},{36,28,40,1,2,2},{10,29,5,1,2,2},{25,29,6,1,2,2},{40,29,36,1,2,2},{6,30,1,1,2,2},
  {18,30,4,1,2,2},{35,30,3,1,2,2},{66,30,7,1,2,2},{70,7,8,2,3,3},{62,13,2,6,3,3},{58,21,3,3,3,3},{23,23,8,1,3,3},{60,18,2,4,3,3},{66,9,7,1,3,3},{72,23,6,1,3,3},{83,10,2,3,3,3},{79,20,2,3,3,3},
  {78,8,3,2,3,3},{65,10,3,2,3,3},{57,23,2,3,3,3},{64,11,1,5,3,3},{61,15,2,5,3,3},{53,27,4,1,3,3},{51,28,4,1,3,3},{49,29,4,1,3,3},{81,9,2,2,3,3},{56,25,2,2,3,3},{83,6,3,1,3,3},{71,4,3,1,3,3},
  {78,21,3,2,3,3},{59,20,1,5,3,3},{85,9,2,1,3,3},{83,16,2,1,3,3},{81,19,1,2,3,3},{77,3,2,1,3,3},{73,3,2,1,3,3},{77,4,1,1,3,3},{73,6,1,1,3,3},{84,7,1,1,3,3},{69,8,1,1,3,3},{68,10,1,1,3,3},
  {82,11,1,1,3,3},{65,12,1,1,3,3},{85,13,1,1,3,3},{70,22,1,1,3,3},{77,22,1,1,3,3},{55,26,1,1,3,3},{70,7,8,2,4,4},{69,8,12,1,4,4},{79,9,4,1,4,4},{66,9,4,1,4,4},{83,10,2,2,4,4},{79,20,3,1,4,4},
  {71,4,3,1,4,4},{65,10,3,1,4,4},{62,13,1,3,4,4},{78,21,2,1,4,4},{73,3,2,1,4,4},{64,11,2,1,4,4},{61,15,1,2,4,4},{73,6,1,1,4,4},{82,10,1,1,4,4},{64,12,1,1,4,4},{63,13,1,1,4,4},{60,18,1,1,4,4},
  {81,19,1,1,4,4},{80,16,2,1,5,4},{74,1,1,2,5,4},{68,3,2,1,5,4},{73,2,1,1,5,4},{85,3,1,1,5,4}
 }}
end
local function dye(target, name, spec)
 local w,h=spec[1],spec[2]
 local palette=spec[3]
 for k,p in ipairs(palette) do palette[k]=Color3.fromRGB(p[1],p[2],p[3]) end
 local since=os.clock()
 for i,a in ipairs(spec[4]) do
  if finished then return false end
  local q=frame(name,nil,UDim2.fromScale(a[3]/w,a[4]/h),UDim2.fromScale(a[1]/w,a[2]/h),palette[a[5]])
  q.ZIndex=a[6]
  if name=="Ink" then
   q.Parent=(a[2]>=20 and letterInk or topInk)
   if a[2]>=20 then table.insert(revealParts,{part=q,x=a[1]/w,w=a[3]/w,h=a[4]/h});q.Visible=false end
  else q.Parent=target end
  if i%36==0 or os.clock()-since>.003 then task.wait(); since=os.clock() end
 end
 return not finished
end
local function relayout()
 local size=matte.AbsoluteSize
 if size.X<240 or size.Y<240 then return end
 if lastGuiSize and size==lastGuiSize then return end
 lastGuiSize=size;layoutChanged=os.clock()
 local portrait=size.Y>size.X
 if not canvasW then
  canvasW,canvasH=math.max(size.X,size.Y)-4,math.min(size.X,size.Y)-4
  lockedScale=math.min(canvasW*.67/890,canvasH*.55/336,880/890)
  wordW,wordH=math.round(890*lockedScale),math.round(336*lockedScale)
 end
 -- One fixed landscape canvas: OS rotation never recalculates the title's size.
 for _,canvas in ipairs({titleCanvas,waveCanvas,foamCanvas}) do
  canvas.Size=UDim2.fromOffset(canvasW,canvasH)
  canvas.Position=UDim2.fromScale(.5,.5)
  canvas.Rotation=portrait and 90 or 0
 end
 word.Size=UDim2.fromOffset(wordW,wordH);word.Position=UDim2.fromScale(.5,.462)
 letterClip.Size=FULL;letterInk.Size=UDim2.fromOffset(wordW,wordH)
 local ww=wordW*.64
 tide.Size=UDim2.fromOffset(math.round(ww),math.round(ww*33/88))
 -- Rotation changes orientation only. Keep the readable beat after orientation settles.
 -- Artwork/reveal age is not rewound by rotation.
end
local function chargeAlpha(a)
 for _,frag in ipairs(markParts) do frag.BackgroundTransparency=math.clamp(a,0,1) end
end
local function resetArt()
 if not artOpen then return end
 artOpen=false;age=0;artSkipped=false
 word.Visible=false;tide.Visible=false;veil.Visible=false
 stamp.Visible=false;chargeAlpha(0)
end
local function look(now)
 local size=matte.AbsoluteSize
 local wide=size.X>size.Y
 if size.X<240 or size.Y<240 then viewport,stableFor=nil,nil;return false,wide end
 if not viewport or size~=viewport then viewport,stableFor=size,now end
 return artOpen or now-stableFor>=.050,wide
end
local function chamber()
	local cam = workspace.CurrentCamera
	if not cam or cam.ViewportSize.X < 32 or cam.ViewportSize.Y < 32 then return end
	local subject = cam.CameraSubject
	if not subject or not subject:IsDescendantOf(workspace) then return end
	local target = subject:IsA("Humanoid") and subject.RootPart or subject:IsA("BasePart") and subject
	if not target and subject:IsA("Model") then target = subject.PrimaryPart end
	if not target or not target:IsA("BasePart") or not target:IsDescendantOf(workspace) then return end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") or not rootPart:IsDescendantOf(workspace) then return end
	if player:GetAttribute("InRound") == true then
		local arena = workspace:FindFirstChild("Arena")
		if not arena or not arena:FindFirstChildWhichIsA("BasePart", true) then return end
	else
		local lobby = workspace:FindFirstChild("LobbyHub")
		local deck = lobby and lobby:FindFirstChild("MainPlatform")
		if not deck or not deck:IsA("BasePart") then return end
		-- The real join spawn sits on this deck. Its presence alone doesn't mean the local character arrived there.
		local at = deck.CFrame:PointToObjectSpace(rootPart.Position)
		if math.abs(at.X) > deck.Size.X*.5 + 26 or math.abs(at.Z) > deck.Size.Z*.5 + 26
			or at.Y < -8 or at.Y > deck.Size.Y*.5 + 44 then return end
	end
	local diff = target.Position - cam.CFrame.Position
	local dist = diff.Magnitude
	if dist > 200 then return end
	if dist > 3 and cam.CFrame.LookVector:Dot(diff.Unit) < .20 then return end
	-- With this check the uninitialized origin/sky camera does not count as a rendered game view.
	if dist > 25 and (cam.Focus.Position - target.Position).Magnitude > 48 and cam.CFrame.LookVector:Dot(diff.Unit) < .82 then return end
	return cam, subject, cam.ViewportSize, target, dist, character
end
local function ease(x) local r=math.clamp(x,0,1);return r*r*(3-2*r) end
local function keepArt(dt,usable)
 if not usable then return end
 if not painted or not wordW then return end
 if not artOpen then
  artOpen=true;age=0;word.Visible=true;tide.Visible=artworkUsable
  veil.BackgroundTransparency=1;veil.Visible=false
 else age+=math.clamp(dt,0,.070) end
 local sweep=ease((age-.08)/1.02)
 -- Per-rectangle reveal works even when the landscape canvas is rotated.
 if sweep~=lastReveal then
  lastReveal=sweep
  for _,r in ipairs(revealParts) do
   local width=math.clamp(sweep-r.x,0,r.w)
   r.part.Visible=width>0;r.part.Size=UDim2.fromScale(width,r.h)
  end
 end
 topInk.GroupTransparency=1-ease((age-.68)/.47)
 -- The wave's crest travels with the reveal front instead of bobbing below a finished title.
 local ww=wordW*.64
 local front=(canvasW-wordW)*.5+wordW*sweep
 local crestX=ww*(74/88-.5)
 tide.Position=UDim2.fromOffset(front-crestX,canvasH*.462+wordH*.20)
 tide.GroupTransparency=ease((age-1.02)/.34)
 if reduced then
  tide.Visible=false;topInk.GroupTransparency=0
  for _,r in ipairs(revealParts) do r.part.Visible=true;r.part.Size=UDim2.fromScale(r.w,r.h) end
 else
  tide.Visible=artworkUsable and age<1.36
 end
 local tick=math.floor(age*30)
 if tick~=lastFoamTick then
  lastFoamTick=tick
  for i,frag in ipairs(foamParts) do
   local life=(age*1.6+i*.137)%1
   local behind=(i%5)*wordW*.025
   local lift=math.sin(life*math.pi)*(9+(i%4)*5)*lockedScale
   frag.Position=UDim2.fromOffset(front-behind-life*wordW*.12,canvasH*.462+wordH*.13-lift)
   frag.BackgroundTransparency=math.clamp(life*.8+ease((age-1.0)/.4),0,1)
   frag.Visible=not reduced and age>.08 and age<1.4
  end
 end
end
local function pull(cam, subject, target, dist, character, p)
 if not slideCamera or not hasBinds or motionDisabled() or cam.CameraType~=Enum.CameraType.Custom
  or player:GetAttribute("InRound")==true or player:GetAttribute("RoundFrozen")==true
  or player:GetAttribute("Spectating")==true or not target:IsDescendantOf(character) or dist<7 or dist>85 then slideCamera=false;return end
 local amount=math.min(3.1,dist*.19)*(1-p)
 if amount<=.06 then return end
 local c=cam.CFrame
 if workspace:Raycast(c.Position,c.LookVector*amount) then slideCamera=false;return end
 cam.CFrame=c*CFrame.new(0,0,-amount)
 addedCamera={cam=cam,subject=subject,base=c,written=cam.CFrame}
end
local function clearPose(preserveArt)
 phase="stay";exitAge=0;exitLocked=nil;slideCamera=false
 frames,startValid,lastCam,lastSubject,lastViewport=0,nil,nil,nil,nil
 for _,b in pairs(layers) do b.Position=UDim2.fromScale(0,0) end
 matte.BackgroundTransparency=0
 glow.Visible=false
 if not preserveArt then
  resetArt();word.Visible=false;tide.Visible=false;veil.Visible=false
 elseif artOpen then
  word.Visible=true;tide.Visible=false;veil.Visible=false
 end
 undoCamera()
end
local function dock(now, elapsed, usable, wide, dt)
 local camera,subject,vp,target,dist,character
 if game:IsLoaded() then camera,subject,vp,target,dist,character=chamber() end
 local vpMatch=vp and ((vp.X>vp.Y)==wide)
 if phase=="out" then
  if not camera or not vpMatch or wide~=exitLocked.wide or camera~=exitLocked.cam or subject~=exitLocked.subject or vp~=exitLocked.vp
    or lastGuiSize~=exitLocked.gui then clearPose(true);keepArt(0,usable);return end
  exitAge+=math.min(math.max(dt,0),.085)
  if exitAge>=exitSpeed then finish();return end
  -- Fade the title into an opaque black cover, then reveal gameplay once.
  local inkEnd=exitSpeed*.625
  if exitAge<inkEnd then
   matte.BackgroundTransparency=0
   veil.Visible=true;veil.BackgroundTransparency=1-ease(exitAge/inkEnd)
  else
   word.Visible=false;tide.Visible=false;veil.Visible=false
   matte.BackgroundTransparency=ease((exitAge-inkEnd)/(exitSpeed-inkEnd))
  end
  return
 end
 if not camera or not vpMatch or (not wide and elapsed<PORTRAIT_ESCAPE) then frames,startValid=0,nil;return end
 if camera~=lastCam or subject~=lastSubject or vp~=lastViewport or not startValid then
  lastCam,lastSubject,lastViewport=camera,subject,vp
  frames,startValid=1,now
 else frames+=1 end
 if frames<3 or now-startValid<.067 or (layoutChanged and now-layoutChanged<.055) then return end
 local remaining=CAP-elapsed
 if not usable or not painted or not artOpen or age<MIN_ART or (layoutChanged and now-layoutChanged<2.25) then return end
 exitLocked={cam=camera,subject=subject,vp=vp,wide=wide,gui=lastGuiSize}
 phase,exitAge="out",0
 slideAt=false;slideCamera=false
 exitSpeed=math.min(EXIT,math.max(.07,remaining-.10))
 matte.BackgroundTransparency=0
 veil.BackgroundTransparency=1;veil.Visible=true

end
local function tick(dt)
 if finished then return end
 local now=os.clock();local elapsed=now-start
 if elapsed>=CAP then finish();return end
 relayout()
 if now>=nextChat and elapsed<CAP-.25 then nextChat=now+.25;holdChat() end
 if not nativeCut then
  if layers.matte.Parent.Parent==pg and lastGuiSize and matte.BackgroundTransparency==0 then startFrames+=1 else startFrames=0 end
  if startFrames>=2 then nativeCut=true;pcall(function() RF:RemoveDefaultLoadingScreen() end) end
 end
 if not nativeCut then return end
 local usable,wide=look(now)
 reduced=motionDisabled()
 if phase~="out" then keepArt(dt,usable) end
 dock(now,elapsed,usable,wide,dt)
end
local function safe(dt)
 local ok,why=pcall(tick,tonumber(dt) or 1/60)
 if not ok then
  pcall(function() clearPose();word.Visible=false;tide.Visible=false;veil.Visible=false;stamp.Visible=false;chargeAlpha(0) end)
  if hasBinds then pcall(function() run:UnbindFromRenderStep(SHOW) end) end
  if frameSignal then pcall(function() frameSignal:Disconnect() end) end
  warn("[StormbreakJoin] cover timed fallback: "..tostring(why))
 end
end
local ok,err=pcall(function()
 flag("SOPLoading",true);flag("SOPLoadingDone",false)
 local c1,m1=layer("SOPLoadingScreen",999996)
 local c2,m2=layer("SOPStormbreakWave",999997)
 local c3,m3=layer("SOPStormbreakTitle",999998)
 local c4,m4=layer("SOPStormbreakTransition",999999)
 layers={matte=m1,wave=m2,title=m3,fx=m4}
 matte=frame("StormbreakMatte",m1,UDim2.new(1,4,1,4),UDim2.fromOffset(-2,-2),BLACK);matte.Active=true
 glow=frame("Feather",m1,UDim2.new(1,4,0,24),UDim2.new(0,-2,1,0),BLACK);glow.Visible=false
 -- The gradient is optional decorative feathering; the normal matte remains valid if it cannot be built.
 pcall(function()
  local g=make("UIGradient","FeatherFalloff",nil);g.Rotation=90
  g.Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)};g.Parent=glow
 end)
 if not glow:FindFirstChildOfClass("UIGradient") then glow.Size=UDim2.new(1,4,0,0) end
 titleCanvas=frame("LandscapeTitleCanvas",m3,FULL,UDim2.fromScale(.5,.5),nil);titleCanvas.AnchorPoint=Vector2.new(.5,.5)
 waveCanvas=frame("LandscapeWaveCanvas",m2,FULL,UDim2.fromScale(.5,.5),nil);waveCanvas.AnchorPoint=Vector2.new(.5,.5)
 foamCanvas=frame("LandscapeFoamCanvas",m3,FULL,UDim2.fromScale(.5,.5),nil);foamCanvas.AnchorPoint=Vector2.new(.5,.5);foamCanvas.ZIndex=8
 word=frame("StormbreakLogo",nil,FULL,UDim2.fromScale(.5,.462),nil);word.AnchorPoint=Vector2.new(.5,.5);word.Visible=false
 topInk=make("CanvasGroup","SurviveInk",word);topInk.Size=FULL;topInk.BackgroundTransparency=1;topInk.GroupTransparency=1
 letterClip=frame("PillarsReveal",word,UDim2.fromScale(0,1),UDim2.fromScale(0,0),nil);letterClip.ClipsDescendants=false
 letterInk=frame("PillarsInk",letterClip,FULL,UDim2.fromScale(0,0),nil)
 tide=make("CanvasGroup","StormbreakTide",nil);tide.Size=FULL;tide.BackgroundTransparency=1;tide.AnchorPoint=Vector2.new(.5,.5);tide.Visible=false
 for i=1,18 do
  local c=i%6==0 and Color3.fromRGB(255,214,116) or (i%2==0 and Color3.fromRGB(139,231,213) or Color3.fromRGB(42,163,170))
  local frag=frame("CrestFoam"..i,foamCanvas,UDim2.fromOffset(i%3==0 and 5 or 3,i%3==0 and 2 or 3),UDim2.fromScale(0,0),c)
  frag.BorderSizePixel=0;frag.Visible=false;frag.ZIndex=9;table.insert(foamParts,frag)
 end
 veil=frame("InkFade",m4,FULL,UDim2.fromScale(0,0),BLACK);veil.ZIndex=1;veil.Visible=false
 stamp=frame("UnusedJoinMark",m4,UDim2.fromOffset(0,0),UDim2.fromScale(0,0),nil)
 stamp.Visible=false;markParts={}
 tap=make("ImageButton","TapBlock",word);tap.Size=FULL;tap.Image="";tap.BackgroundTransparency=1;tap.AutoButtonColor=false;tap.Selectable=false;tap.ZIndex=4
 -- No tap shortcut: this invisible button swallows taps on the title during the hold so stray taps don't reach the game. It never skips.
 for _,s in ipairs({c1,c2,c3,c4}) do
  local stale=pg:FindFirstChild(s.Name);if stale and stale:IsA("ScreenGui") then stale:Destroy() end
  s.Parent=pg
 end
 relayout();holdChat()
 sizeSignal=matte:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
 task.delay(CAP,finish)
 hasBinds=pcall(function()run:BindToRenderStep(PRE,PRIORITY-1,undoCamera);run:BindToRenderStep(SHOW,PRIORITY+2,safe)end)
 if not hasBinds then
  pcall(function()run:UnbindFromRenderStep(PRE);run:UnbindFromRenderStep(SHOW)end)
  frameSignal=run.RenderStepped:Connect(safe)
 end
 preparing=true
 task.defer(function()
  local result,problem=pcall(function()
   local a,b=artData()
   if not dye(word,"Ink",a) then return end
   local worked,shown=pcall(dye,tide,"TideInk",b)
   if finished then return end
   artworkUsable=worked and shown
   if artworkUsable then tide.Parent=waveCanvas end
   word.Parent=titleCanvas;painted=true
  end)
  preparing=false
  if not result then warn("[StormbreakJoin] keeping graphic fallback: "..tostring(problem)) end
 end)
end)
if not ok then warn("[StormbreakJoin] startup: "..tostring(err));finish() end
