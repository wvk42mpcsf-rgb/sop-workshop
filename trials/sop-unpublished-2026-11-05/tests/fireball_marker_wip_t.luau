local l=require("@lune/luau") local fs=require("@lune/fs")
local src=fs.readFile("/tmp/h/lb/ItemVFXBoost_lb.lua")
print("compile",pcall(l.compile,src)==true)
local s=src:find("local fbMarkers, fbLive",1,true) local e=src:find("ItemFXH.proj = function",s,true)
local code=src:sub(s,e-1)
local function Vv(x,y,z) local t={X=x,Y=y,Z=z} return setmetatable(t,{__add=function(a,b) return Vv(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,__sub=function(a,b) return Vv(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,__mul=function(a,b) if type(a)=="number" then a,b=b,a end return Vv(a.X*b,a.Y*b,a.Z*b) end}) end
local V3={new=Vv}
local mode="floor" local created={} local low=false
local floorY=0
local WS={Raycast=function(_,a,d) 
  if mode=="none" then return nil end
  if a.Y>floorY and a.Y+d.Y<=floorY then local f=(a.Y-floorY)/(a.Y-(a.Y+d.Y)) return {Position=Vv(a.X+d.X*f,floorY,a.Z+d.Z*f),Normal={Y=mode=="wall" and 0 or 1},Instance={FindFirstAncestorOfClass=function() return nil end}} end end}
local folder={}
local V={low=function() return low end,folder=function() return folder end}
local function newPart() local p={Parent=nil,Destroyed=false} p.Destroy=function(s) s.Parent=nil s.Destroyed=true end table.insert(created,p) return p end
local Instance={new=function() return newPart() end}
local Debris={AddItem=function() end}
local delays={}
local task={delay=function(t,f) table.insert(delays,f) end}
local Defs={Items={Fireball={proj={blastRadius=9,life=3.5}}}}
local CFrame={new=function() return {} end,Angles=function() return {} end}
CFrame=setmetatable(CFrame,{})
local mt={__mul=function(a) return a end}
CFrame.new=function() return setmetatable({},mt) end
local env_chunk=l.load("local V,Defs,Workspace,Debris,Vector3,Instance,Enum,RaycastParams,CFrame,math,typeof,type,ipairs,pcall,task,tonumber,Color3=...\n"..code.."\nreturn fbMark,fbClear,function() return fbLive end")
local fbMark,fbClear,live=env_chunk(V,Defs,WS,Debris,V3,Instance,{RaycastFilterType={Exclude=1},PartType={Cylinder=1},Material={Neon=1}},{new=function() return {} end},CFrame,math,function(v) return type(v)=="table" and "Vector3" or type(v) end,type,ipairs,pcall,task,tonumber,{fromRGB=function() return 1 end})
local p,f=0,0 local function chk(n,c) if c then p+=1 else f+=1 print("FAIL",n) end end
-- typeof stub: tables report Vector3 (origin/v0 only used)
local o,v=Vv(0,20,0),Vv(30,0,0)
fbMark("a",o,v,55,nil)
chk("floor landing makes 2 discs",#created==2 and live()==1)
fbClear("a") chk("projEnd clears discs + count",created[1].Destroyed and created[2].Destroyed and live()==0)
fbMark("a",o,v,55,nil) fbMark("a",o,v,55,nil) chk("same sid not duplicated",live()==1)
fbMark("b",o,v,55,nil) fbMark("c",o,v,55,nil) fbMark("d",o,v,55,nil) chk("cap 3",live()==3)
for _,s in {"a","b","c","d"} do fbClear(s) end
low=true fbMark("a",o,v,55,nil) fbMark("b",o,v,55,nil) chk("low detail cap 1",live()==1) fbClear("a") low=false
mode="wall" local n=#created fbMark("w",o,v,55,nil) chk("wall hit: no zone",#created==n and live()==0)
mode="none" fbMark("x",o,v,55,nil) chk("no landing in life: none",live()==0)
mode="floor" fbMark("y",nil,v,55,nil) fbMark("y",o,nil,55,nil) fbMark("y",o,v,nil,nil) chk("bad args ignored",live()==0)
-- timed self-clean even if projEnd never arrives
fbMark("z",o,v,55,nil) for _,fn in delays do fn() end chk("timer self-clears count",live()==0)
print("pass",p,"fail",f)
