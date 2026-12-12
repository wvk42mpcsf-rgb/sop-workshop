-- PATCHED COPY (video-bug fixes, Dec 12 2026). Original: live-v1405 pack 44, StarterPlayer/StarterPlayerScripts/LobbyArenaScreenClient.client.lua
-- Apply on import over the live script. See overhaul/patches/video-bugs/FIXES.md

-- LobbyArenaScreenClient (Tab overnight lane, Nov 7 2026, SOP Test): draws the ARENA LIVE screen (Workspace.LobbyArenaScreen,
-- built by ServerScriptService.LobbyArenaScreen) and adds its two prompts for this player.
-- The face is the Shop's look on a dark screen: white FredokaOne with thick ink outlines, white cards with 3-stop gradients,
-- ink outlines and hard drops (ReplicatedStorage.SopUI primitives). What it shows comes ONLY from what the game already sends
-- every client: RoundUIEvent (Intermission / Countdown / RoundStart / TimerUpdate / AliveCount / KillFeed / WaterDeath / Winner /
-- WaterLevel / SuddenDeath / ResetToLobby) and ReplicatedStorage.SpectateFocusEvent's "Alive" attribute (who is still standing).
-- Prompts: "Watch Live" = this player's own Spectate panel (PlayerGui.SpectateGUI, same as the HUD Spectate button; only while a
-- round is live and you are not in it), "How to Play" = PlayerGui.HowToPlayGUI. Nothing is sent to the server. Says "blessing".
-- ROLLBACK: delete this script (the screen stays dark) and ServerScriptService.LobbyArenaScreen (no screen).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local K = require(RS:WaitForChild("SopUI"))
local frame, corner, stroke, otext, img, new, hex = K.frame, K.corner, K.stroke, K.otext, K.img, K.new, K.hex
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(21, 19, 31)
local FONT = Enum.Font.FredokaOne

local model = workspace:WaitForChild("LobbyArenaScreen", 60)
if not model then return end
local face = model:WaitForChild("Screen", 20)
local lamp = model:FindFirstChild("LiveLamp")
local anchor = model:WaitForChild("PromptAnchor", 20)
local crestFace = model:FindFirstChild("CrestFace")
if not face then return end

local PPS = 40
local CW, CH = math.floor((face:GetAttribute("SurfaceW") or 24) * PPS), math.floor((face:GetAttribute("SurfaceH") or 13.5) * PPS)
local sg = new("SurfaceGui", { Name = "ArenaLiveFace", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = PPS, LightInfluence = 0, Brightness = 1.4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	MaxDistance = 260, Adornee = face, ClipsDescendants = true }, pg)
local root = frame(sg, { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("1B1F3B") })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("262B52"), hex("141733")) }, root)

-- ---------- helpers ----------
local function card(parent, x, y, w, h, pal, r, z, name)
	local holder = frame(parent, { Name = name or "Card", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.35, ZIndex = z })
	corner(d, r)
	local f = frame(holder, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, ClipsDescendants = true })
	corner(f, r)
	stroke(f, 4)
	local g = K.grad(f, pal or "grey")
	K.gloss(f, h, r, z + 1)
	return f, holder, g
end
local function setPal(g, pal) g.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) end
local function fitText(l, s, size, maxW)
	local w = K.textW(s, size)
	l.TextSize = w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
local function label(parent, p)
	local l, set, sh = otext(parent, p)
	return function(txt, col)
		if p.fit then fitText(l, txt, p.size, p.w - 6) if sh then sh.TextSize = l.TextSize end end
		set(txt, col)
	end, l, sh
end

-- ---------- header: ARENA title + state pill ----------
local setTitle = label(root, { name = "Title", text = "ARENA LIVE", x = 26, y = 14, w = 460, h = 70, size = 56, sw = 12, sh = 5, z = 5,
	alignX = Enum.TextXAlignment.Left })
local pillF, pillH, pillG = card(root, CW - 26 - 330, 18, 330, 62, "grey", 31, 5, "StatePill")
local setPill = label(pillF, { name = "PillText", text = "WAITING", x = 0, y = -1, w = 322, h = 56, size = 32, sw = 8, sh = 3, z = 10, fit = true })

-- ---------- body panes ----------
local body = frame(root, { Name = "Body", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 1, -96), ZIndex = 2 })
local livePane = frame(root, { Name = "Live", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15161C"), ZIndex = 30, Visible = false })
local idlePane = frame(body, { Name = "Idle", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = true })
local BH = CH - 96

-- LIVE board replacement. Schematic only: no avatar/model asset cloning or gameplay-world changes.
local function mapText(parent, name, text, x, y, w, h, size, color, align)
 return new("TextLabel", {Name=name, Text=text, Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,h),
  BackgroundTransparency=1, BorderSizePixel=0, Font=FONT, TextSize=size, TextColor3=color or WHITE,
  TextXAlignment=align or Enum.TextXAlignment.Center, TextYAlignment=Enum.TextYAlignment.Center,
  ZIndex=42}, parent)
end
new("UIGradient", {Rotation=90, Color=ColorSequence.new(hex("24252D"),hex("15161C"))},livePane)
frame(livePane,{Name="HeaderRule",Position=UDim2.fromOffset(26,94),Size=UDim2.new(1,-52,0,2),BackgroundColor3=hex("373841"),ZIndex=40})
mapText(livePane,"MapTitle","ARENA",30,14,214,70,54,WHITE,Enum.TextXAlignment.Left)
local liveDot=frame(livePane,{Name="LiveDot",Position=UDim2.fromOffset(253,36),Size=UDim2.fromOffset(18,18),BackgroundColor3=hex("FF5265"),ZIndex=42}) corner(liveDot,9)
mapText(livePane,"LiveWord","LIVE",286,27,100,42,26,hex("FF7C88"),Enum.TextXAlignment.Left)
local mapTimeBox=frame(livePane,{Name="MapTimeBox",Position=UDim2.fromOffset(CW-192,21),Size=UDim2.fromOffset(164,55),BackgroundColor3=hex("30313A"),ZIndex=41}) corner(mapTimeBox,18) stroke(mapTimeBox,1,hex("484954"))
local mapTime=mapText(mapTimeBox,"MapTime","",0,0,164,55,39)
-- Batch 17: latest-eliminations ticker. pushFeed() has collected KillFeed/WaterDeath
-- since Nov 7 but nothing ever displayed it; the LIVE board never said WHO went out.
-- One right-aligned label in the free header space between LIVE and the timer, last 2 outs.
local mapFeed=mapText(livePane,"MapFeed","",400,24,CW-192-400-16,48,20,hex("FFD166"),Enum.TextXAlignment.Right)
local countHolder=frame(livePane,{Name="MapCountHolder",Position=UDim2.fromOffset(38,139),Size=UDim2.fromOffset(204,163),ZIndex=42})
local countScaled=frame(countHolder,{Name="CountScaled",Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(204/1.54,163/1.54),ZIndex=42})
new("UIScale",{Scale=1.54},countScaled)
local mapCount=mapText(countScaled,"MapRemaining","0",0,0,204/1.54,163/1.54,100)
mapText(livePane,"MapStanding","STANDING",38,284,204,40,27,hex("C9CAD2"))
local mapWater=frame(livePane,{Name="MapWater",Position=UDim2.fromOffset(38,374),Size=UDim2.fromOffset(214,161),BackgroundColor3=hex("23252E"),ZIndex=41}) corner(mapWater,20) stroke(mapWater,1,hex("3C404B"))
-- Two short strokes are a water signal, not an extra instruction panel.
for i,dy in ipairs({0,8})do
 local wave=frame(mapWater,{Name="WaterWave"..i,Position=UDim2.fromOffset(26,36+dy),Size=UDim2.fromOffset(40,3),BackgroundColor3=hex("70CBF1"),Rotation=-5,ZIndex=42}) corner(wave,2)
end
local mapWaterWord=mapText(mapWater,"MapWaterWord","CALM",80,19,122,42,25,hex("ADE4FA"),Enum.TextXAlignment.Left)
local mapTrack=frame(mapWater,{Name="MapWaterTrack",Position=UDim2.fromOffset(24,84),Size=UDim2.fromOffset(166,20),BackgroundColor3=hex("141A25"),ZIndex=42}) corner(mapTrack,10)
local mapFill=frame(mapTrack,{Name="MapWaterFill",Size=UDim2.fromScale(0,1),BackgroundColor3=hex("70CBF1"),ZIndex=43}) corner(mapFill,10)
local mapPercent=mapText(mapWater,"MapPercent","0%",24,114,166,36,23,hex("A8B4C6"))
local MW,MH=CW-330,CH-180
local mapView=new("ViewportFrame",{Name="ArenaDiagram",Position=UDim2.fromOffset(310,116),Size=UDim2.fromOffset(MW,MH),
 BackgroundTransparency=1,BorderSizePixel=0,Ambient=Color3.new(0.58,0.58,0.58),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1),ZIndex=41},livePane)
local mapWorld=new("WorldModel",{Name="DiagramWorld"},mapView)
local mapCamera=new("Camera",{Name="DiagramCamera"},mapView)
mapView.CurrentCamera=mapCamera
local mapOverlay=frame(livePane,{Name="DiagramMarkers",Position=mapView.Position,Size=mapView.Size,ClipsDescendants=true,ZIndex=43})
local legendDot=frame(livePane,{Name="FighterLegendDot",Position=UDim2.fromOffset(CW/2+83,CH-50),Size=UDim2.fromOffset(14,14),BackgroundColor3=WHITE,ZIndex=42}) corner(legendDot,7)
mapText(livePane,"FighterLegend","FIGHTERS",CW/2+110,CH-65,150,44,22,hex("C9CDD7"),Enum.TextXAlignment.Left)
local function diagramPart(name,size,color)
 return new("Part",{Name=name,Size=size,Color=color,Material=Enum.Material.SmoothPlastic,Anchored=true,
 CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,TopSurface=Enum.SurfaceType.Smooth,BottomSurface=Enum.SurfaceType.Smooth},mapWorld)
end
local mapGround=diagramPart("DiagramWater",Vector3.new(0.6,440,440),hex("1B2B36"))
mapGround.Shape=Enum.PartType.Cylinder
mapGround.CFrame=CFrame.new(0,0,0)*CFrame.Angles(0,0,math.rad(90))
local mapCaps,mapMarkers={},{}
local mapCenterX,mapCenterZ,mapExtent=200,0,220
local function mapCameraFit()
 local yaw=math.rad(28);local distance=mapExtent*24
 local horizontal=distance*math.sqrt(1-0.586^2)
 mapCamera.FieldOfView=math.deg(2*math.atan((mapExtent*2.22*MH/MW)/(2*distance)))
 local position=Vector3.new(math.sin(yaw)*horizontal,distance*0.586,math.cos(yaw)*horizontal)
 local back=(position-Vector3.new(0,8,0)).Unit
 local right=Vector3.yAxis:Cross(back).Unit
 local up=back:Cross(right).Unit
 mapCamera.CFrame=CFrame.fromMatrix(position,right,up,back)
end
mapCameraFit()
local function markerAt(index)
 local m=mapMarkers[index]
 if m then return m end
 m=frame(mapOverlay,{Name="Fighter"..index,AnchorPoint=Vector2.new(0.5,1),Size=UDim2.fromOffset(20,29),ZIndex=44,Visible=false})
 local stem=frame(m,{Name="Stem",Position=UDim2.fromOffset(8,16),Size=UDim2.fromOffset(4,10),BackgroundColor3=WHITE,ZIndex=44}) corner(stem,2)
 local head=frame(m,{Name="Head",Position=UDim2.fromOffset(1,0),Size=UDim2.fromOffset(18,18),BackgroundColor3=WHITE,ZIndex=45}) corner(head,9) stroke(head,2,hex("1C2230"))
 local dot=frame(head,{Name="Dot",Position=UDim2.fromOffset(6,6),Size=UDim2.fromOffset(6,6),BackgroundColor3=hex("596574"),ZIndex=46}) corner(dot,3)
 mapMarkers[index]=m
 return m
end
local function finiteMapNumber(n)return type(n)=="number"and n==n and n>-math.huge and n<math.huge end
local function readMapFighters()
 local ev=RS:FindFirstChild("SpectateFocusEvent")
 local raw=ev and ev:GetAttribute("Alive")or""
 local list,seen={},{}
 if type(raw)~="string"then return list end
 for line in raw:gmatch("[^\n]+")do
  local key,name,coords=line:match("^([^\t]+)\t([^\t]*)\t([^\t]+)$")
  if key and #key<=80 and not seen[key]then
   local valid=key:match("^P%d+$")~=nil or(key:sub(1,1)=="B"and#key>1)
   local xs,ys,zs=coords:match("^(%-?%d+),(%-?%d+),(%-?%d+)$")
   local x,y,z=tonumber(xs),tonumber(ys),tonumber(zs)
   if valid and finiteMapNumber(x)and finiteMapNumber(y)and finiteMapNumber(z)then
    seen[key]=true
    if #list<12 then table.insert(list,{key=key,name=name,x=x,y=y,z=z})end
   end
  end
 end
 return list
end
local function drawArenaDiagram(list)
 local arena=workspace:FindFirstChild("Arena")
 local middle=arena and arena:FindFirstChild("MiddlePillar")
 local middleTop=middle and middle:FindFirstChild("capital_geom",true)
 if middleTop and middleTop:IsA("BasePart")then mapCenterX,mapCenterZ=middleTop.CFrame.Position.X,middleTop.CFrame.Position.Z end
 local seen={};local needExtent=220
 if arena then
  for _,model in ipairs(arena:GetChildren())do
   local index=tonumber(model.Name:match("^Outer(%d+)$"))
   if model.Name=="MiddlePillar"or(index and index>=1 and index<=12 and index%1==0)then
    local top=model:FindFirstChild("capital_geom",true)
    if top and top:IsA("BasePart")then
     local cap=mapCaps[model.Name]
     if not cap then cap=diagramPart("Pillar_"..model.Name,Vector3.new(49,14,49),top.Color)mapCaps[model.Name]=cap end
     local dx,dz=top.CFrame.Position.X-mapCenterX,top.CFrame.Position.Z-mapCenterZ
     local h=model.Name=="MiddlePillar"and 26 or 13
     cap.Size=Vector3.new(top.Size.X,14,top.Size.Z)
     cap.CFrame=CFrame.new(dx,h,dz)
     cap.Color=top.Color
     cap.Transparency=model:GetAttribute("SOPCollapsed")==true and 1 or top.Transparency
     seen[model.Name]=true
     needExtent=math.max(needExtent,math.sqrt(dx*dx+dz*dz)+math.max(top.Size.X,top.Size.Z)/2+24)
    end
   end
  end
 end
 for name,cap in pairs(mapCaps)do if not seen[name]then cap.Transparency=1 end end
 -- Never zoom in as pillars close. No prediction or new server cadence is introduced.
 if needExtent>mapExtent then mapExtent=needExtent end
 mapCameraFit()
 mapGround.Size=Vector3.new(0.6,mapExtent*2,mapExtent*2)
 local aspect=MW/MH;local tangent=math.tan(math.rad(mapCamera.FieldOfView)/2)
 for i,e in ipairs(list)do
  local marker=markerAt(i)
  local dx,dz=e.x-mapCenterX,e.z-mapCenterZ
  local y=dx*dx+dz*dz<25*25 and 44 or 31
  local p=mapCamera.CFrame:PointToObjectSpace(Vector3.new(dx,y,dz))
  local depth=-p.Z
  if depth>0 then
   local x=0.5+p.X/(2*depth*tangent*aspect)
   local yy=0.5-p.Y/(2*depth*tangent)
   marker.Position=UDim2.fromScale(x,yy)
   marker.Visible=x>=0 and x<=1 and yy>=0 and yy<=1
  else marker.Visible=false end
 end
 for i=#list+1,#mapMarkers do mapMarkers[i].Visible=false end
end

-- IDLE (waiting / next round / winner): a big hero line + a sub line + the last winner card
local heroF, _, heroG = card(idlePane, 26, 4, CW - 52, 210, "blue", 26, 3, "HeroCard")
local setHero = label(heroF, { name = "Hero", text = "WAITING FOR PLAYERS", x = 0, y = 18, w = CW - 60, h = 100, size = 84, sw = 16, sh = 6, z = 10, fit = true })
local setSub = label(heroF, { name = "Sub", text = "", x = 20, y = 124, w = CW - 100, h = 70, size = 32, sw = 8, sh = 3, z = 10, fit = true })
local winF = card(idlePane, 26, 232, CW - 52, BH - 232 - 18, "gold", 22, 3, "LastWinner")
local winShot = img(winF, "", { Name = "WinShot", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(BH - 232 - 50, BH - 232 - 50), ZIndex = 11 })
corner(winShot, 60)
local winRing = frame(winF, { Name = "WinRing", Position = winShot.Position, Size = winShot.Size, ZIndex = 12 })
corner(winRing, 60) stroke(winRing, 4)
local setWinTop = label(winF, { name = "WinTop", text = "LAST WINNER", x = BH - 232 - 20, y = 10, w = 600, h = 40, size = 30, sw = 8, sh = 3, z = 10,
	alignX = Enum.TextXAlignment.Left })
local setWinName = label(winF, { name = "WinName", text = "No winner yet", x = BH - 232 - 20, y = 48, w = CW - 52 - (BH - 232) - 30, h = 60, size = 52, sw = 12, sh = 4,
	z = 10, alignX = Enum.TextXAlignment.Left, fit = true })

-- ---------- state ----------
local state = "waiting" -- waiting | countdown | live | winner
local lastWinner, lastWinnerShot = nil, ""
local roundOutcome = "ROUND OVER"
local feed = {}
local aliveCount, aliveMax = 0, 0
local timerSecs, waterPct, sudden = nil, 0, false

local function headshot(userId) return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150" end
local CHIP_PALS = { "sky", "pink", "green", "orange", "purple", "teal", "codes", "gold" }
local function nameHash(s) local h = 0 for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 997 end return h end

local function mmss(s) s = math.max(0, math.floor(s)) return string.format("%d:%02d", math.floor(s / 60), s % 60) end
local lampTween
local function setLamp(on)
	if not lamp then return end
	if lampTween then lampTween:Cancel() lampTween = nil end
	if on then
		lamp.Material = Enum.Material.Neon
		lamp.Color = hex("FF3B4E")
		lampTween = TweenService:Create(lamp, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Color = hex("9C1C2C") })
		lampTween:Play()
	else
		lamp.Material = Enum.Material.SmoothPlastic
		lamp.Color = hex("5A2430")
	end
end

local function redraw()
	local live = state == "live"
	livePane.Visible = live
	idlePane.Visible = not live
	setLamp(live)
	if live then
		setPill("LIVE  " .. (timerSecs and mmss(timerSecs) or ""))
		setPal(pillG, "red")
		local list = readMapFighters()
		if #list > 0 then aliveCount = #list end
		mapCount.Text = tostring(aliveCount)
		mapTime.Text = timerSecs and mmss(timerSecs) or "LIVE"
		local w = math.clamp(waterPct or 0, 0, 100)
		mapWaterWord.Text = w > 0 and "RISING" or (sudden and "COMING" or "CALM")
		mapFill.Size = UDim2.fromScale(w / 100, 1)
		mapFill.Visible = w > 0
		mapPercent.Text = tostring(math.floor(w)) .. "%"
		local f1, f2 = feed[#feed] or "", feed[#feed - 1] or ""
		mapFeed.Text = f2 ~= "" and (f2 .. "\n" .. f1) or f1
		drawArenaDiagram(list)
	else
		if state == "countdown" then
			setPill(timerSecs and ("NEXT ROUND " .. timerSecs) or "GET READY")
			setPal(pillG, "green")
			setPal(heroG, "green")
			setHero(timerSecs and ("NEXT ROUND IN " .. timerSecs) or "GET READY!")
			setSub("Stay in the lobby: you'll be dropped onto a pillar. Knock others off, last one standing wins!")
		elseif state == "winner" then
			setPill("ROUND OVER")
			setPal(pillG, "gold")
			setPal(heroG, "gold")
			setHero(roundOutcome)
			setSub("Next round starts soon. Spin the Daily Wheel or check the Champions while you wait!")
		else
			setPill("WAITING")
			setPal(pillG, "grey")
			setPal(heroG, "blue")
			setHero("WAITING FOR PLAYERS")
			setSub("A round starts as soon as enough players are ready. Hold the prompt below to learn how to play!")
		end
		setWinName(lastWinner or "No winner yet")
		winShot.Image = lastWinnerShot or ""
		winShot.BackgroundTransparency = (lastWinnerShot ~= nil and lastWinnerShot ~= "") and 1 or 0
		winShot.BackgroundColor3 = hex("2A2747")
	end
end

local lastFeedText, lastFeedAt = nil, -math.huge
local function pushFeed(s)
	s = string.gsub(tostring(s or ""), "%s+$", "")
	if s == "" then return end
	-- video-bug Dec 12 (real client: "Noah was eliminated!" showed twice, one second apart): the same
	-- line landing twice back to back is one elimination rendered twice; drop the immediate repeat.
	local now = os.clock()
	if s == lastFeedText and now - lastFeedAt < 2 then return end
	lastFeedText, lastFeedAt = s, now
	table.insert(feed, s)
	while #feed > 6 do table.remove(feed, 1) end
end

local roundEvent = RS:WaitForChild("RoundUIEvent", 30)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(kind, msg)
		if kind == "Intermission" then
			state = "waiting"
			if type(msg) == "string" and string.find(msg, "Get ready", 1, true) then state = "countdown" end
			timerSecs = nil
		elseif kind == "Countdown" then
			local n = type(msg) == "string" and tonumber(string.match(msg, "Starting in (%d+)")) or nil
			if n then state = "countdown" timerSecs = n end
			-- Batch 75: after the last "Starting in N..." the server fires
			-- "Round will start..." (RoundSystem_7 L429, 1 s) and then, while it
			-- waits for a roll cutscene, "Waiting for a cutscene..." every second
			-- (RoundSystem_7 L450, up to 20 s). Neither carries a number, so the
			-- hero/pill kept showing the stale "NEXT ROUND IN 1" for the whole
			-- hold. Clear the number; redraw() falls back to the existing
			-- "GET READY!" line. No new text, no new behaviour.
			if type(msg) == "string" and (string.find(msg, "Waiting for a cutscene", 1, true)
				or string.find(msg, "Round will start", 1, true)) then
				state = "countdown" timerSecs = nil
			end
		elseif kind == "RoundStart" or kind == "RoundBanner" then
			state = "live" feed = {} aliveMax = 0 sudden = false waterPct = 0 timerSecs = nil
		elseif kind == "TimerUpdate" then
			if state ~= "live" then state = "live" end
			timerSecs = tonumber(msg)
		elseif kind == "AliveCount" then
			aliveCount = tonumber(string.match(tostring(msg), "^(%d+)")) or aliveCount
			if state ~= "winner" then state = "live" end
		elseif kind == "KillFeed" or kind == "WaterDeath" then
			pushFeed(string.gsub(tostring(msg), " was eliminated! .*$", " is out!"))
		elseif kind == "WaterLevel" then
			waterPct = tonumber(msg) or waterPct
		elseif kind == "SuddenDeath" then
			sudden = true
		elseif kind == "Winner" then
			state = "winner"
			timerSecs = nil
			local name = type(msg) == "string" and string.match(msg, "^(.-) won the round!$") or nil
			-- The last-winner card is history; the headline describes this round, including draws.
			roundOutcome = name and (name .. " WON!") or "ROUND OVER"
			if not name and type(msg) == "string" and string.find(string.lower(msg), "draw", 1, true) then
				roundOutcome = "DRAW! NO WINNER"
			elseif msg == "Round ended early" then
				roundOutcome = "ROUND ENDED EARLY"
			end
			if name then
				lastWinner = name
				lastWinnerShot = ""
				for _, p in ipairs(Players:GetPlayers()) do
					if p.Name == name or p.DisplayName == name then lastWinnerShot = headshot(p.UserId) break end
				end
			end
		elseif kind == "ResetToLobby" then
			if state == "live" then state = "waiting" end
		else
			return
		end
		redraw()
	end)
end
-- v749: the server's own water % (Workspace SOPWaterPct) is the truth; the event alone missed sudden death
workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	local v = tonumber(workspace:GetAttribute("SOPWaterPct"))
	if v and state == "live" and v ~= waterPct then waterPct = v redraw() end
end)
do
	local ev = RS:WaitForChild("SpectateFocusEvent", 30)
	if ev then ev:GetAttributeChangedSignal("Alive"):Connect(function() if state == "live" then redraw() end end) end
end
-- a player who joins mid-round: the server is already sending TimerUpdate every second, so the screen goes LIVE within 1 s.

-- ---------- crest text ----------
if crestFace then
	local cg = new("SurfaceGui", { Name = "CrestText", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0, ResetOnSpawn = false, Adornee = crestFace, MaxDistance = 220 }, pg)
	otext(cg, { name = "Crest", text = "ARENA", x = 0, y = 2, w = 220, h = 52, size = 44, sw = 10, sh = 4, z = 2 })
end

-- ---------- prompts (local to this player) ----------
local function makePrompt(name, action, object, key, order)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = key
	p.UIOffset = Vector2.new(0, order * 72)
	p.Parent = anchor
	return p
end
if anchor then
	local watch = makePrompt("WatchLive", "Watch Live", "Arena Screen", Enum.KeyCode.E, 0)
	local learn = makePrompt("HowToPlay", "How to Play", "Arena Screen", Enum.KeyCode.R, 1)
	learn.GamepadKeyCode = Enum.KeyCode.ButtonL3
	local function refreshPrompts()
		watch.Enabled = state == "live" and player:GetAttribute("InRound") ~= true
		learn.UIOffset = watch.Enabled and Vector2.new(0, -72) or Vector2.zero -- v749: Watch Live on top
	end
	watch.Triggered:Connect(function()
		if player:GetAttribute("InRound") == true then return end
		local sp = pg:FindFirstChild("SpectateGUI")
		if sp then sp.Enabled = true end
	end)
	learn.Triggered:Connect(function()
		local h = pg:FindFirstChild("HowToPlayGUI")
		if h and player:GetAttribute("InRound") ~= true then h.Enabled = true end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(refreshPrompts)
	if roundEvent then roundEvent.OnClientEvent:Connect(function() task.defer(refreshPrompts) end) end
	refreshPrompts()
end

redraw()
