local l=require("@lune/luau") local fs=require("@lune/fs")
local src=fs.readFile("/tmp/h/handler.lua")
local s=src:find("-- OFFLINE TRIAL (Hookshot)",1,true)
local hb=src:find("RunService.Heartbeat:Connect(function()\n\tif next(grapples) == nil then return end",s,true)
local e=src:find("\nend)\n",hb,true)+5
local code=src:sub(s,e)
-- the grapples table is declared before s in the real file; provide it
local V V=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X^2+t.Y^2+t.Z^2) end if k=="Unit" then local m=math.sqrt(t.X^2+t.Y^2+t.Z^2) return V(t.X/m,t.Y/m,t.Z/m) end end,
 __add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,__sub=function(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
 __mul=function(a,b) if type(a)=="number" then a,b=b,a end return V(a.X*b,a.Y*b,a.Z*b) end}) end
V0=V(0,0,0)
local Vec={new=V,zero=V0}
local clock=0
local osx={clock=function() return clock end}
local hbfn
local RunService={Heartbeat={Connect=function(_,f) hbfn=f end}}
local destroyed={}
local function inst() local t={Parent=nil} t.Destroy=function(s) s.Parent=nil table.insert(destroyed,s) end return t end
local Instance={new=function() return inst() end}
local Debris={AddItem=function() end}
local fx={}
local fxEvent={FireAllClients=function(_,k) table.insert(fx,k) end}
local WS={} 
local function part(attrs,parent,up) local p p={attrs=attrs or {},Parent=parent or WS,CFrame={UpVector={Y=up or 1},PointToObjectSpace=function(_,w) return V(w.X-p.ox,w.Y-p.oy,w.Z) end,PointToWorldSpace=function(_,l) return V(l.X+p.ox,l.Y+p.oy,l.Z) end},ox=0,oy=0}
 p.GetAttribute=function(s,k) return s.attrs[k] end p.IsA=function() return true end p.IsDescendantOf=function(s,o) return s.Parent~=nil and (o==WS or o==s.Parent) end return p end
local grapples={}
local ItemHandler={}
local isFighter=function() return true end
local hum={Health=100} local root={Position=V(0,10,0)} root.FindFirstChild=function(_,n) return root.kids and root.kids[n] end
local char={Parent=WS} char.FindFirstChildOfClass=function() return hum end char.FindFirstChild=function(_,n) if n=="HumanoidRootPart" then return root end end char.IsDescendantOf=function() return false end
local function mk() grapples={} return l.load("local Workspace,RaycastParams,Enum,Instance,Debris,fxEvent,Vector3,os,RunService,pairs,ipairs,next,math,WATER_Y,isFighter,projFolder,ItemHandler,grapples=...\n"..code.."\nreturn grappleTo")(WS,{new=function() return {} end},{RaycastFilterType={Exclude=1}},Instance,Debris,fxEvent,Vec,osx,RunService,pairs,ipairs,next,math,-1,isFighter,{},ItemHandler,grapples) end
local pass,fail=0,0 local function chk(n,c) if c then pass+=1 else fail+=1 print("FAIL",n) end end
-- pr
local pr={shooter=char,def={proj={pullSpeed=80,pullMax=1.4}}}
WS.Raycast=function() return nil end
local g2=mk()
local P=part() P.ox=0 P.oy=0
chk("top hit anchors and reels",g2(pr,V(20,10,0),V(0,1,0),nil,P)==true and grapples[char] and grapples[char].anchor==P)
-- pillar moves down/sideways: dest follows
P.ox=5 P.oy=-2 hbfn() chk("dest follows the moving pillar",grapples[char] and math.abs(grapples[char].dest.X-(20+5)) < 1e-6)
-- collapsed pillar: let go
P.attrs.SOPCollapsed=true hbfn() chk("anchor collapsed: hook lets go (no pull, no hop)",grapples[char]==nil)
P.attrs.SOPCollapsed=nil
-- refuse at hit time
grapples={} local g3=mk() local P2=part({SOPCollapsed=true})
chk("hook on an already collapsed pillar slips off (no reel)",g3(pr,V(20,10,0),V(0,1,0),nil,P2)==false and next(grapples)==nil)
-- crumbling (not collapsed) still holds
local g4=mk() local P3=part({SOPCollapsing=true}) chk("crumbling pillar still holds the hook",g4(pr,V(20,10,0),V(0,1,0),nil,P3)==true)
-- tilted over
local g5=mk() local P4=part() g5(pr,V(20,10,0),V(0,1,0),nil,P4) P4.CFrame.UpVector.Y=0.2 hbfn() chk("tilted-over anchor releases",grapples[char]==nil)
-- water: anchor sinks below water line+3
local g6=mk() local P5=part() g6(pr,V(20,10,0),V(0,1,0),nil,P5) P5.oy=-20 hbfn() chk("anchor sinks into water -> release",grapples[char]==nil)
-- destroyed anchor
local g7=mk() local P6=part() g7(pr,V(20,10,0),V(0,1,0),nil,P6) P6.Parent=nil hbfn() chk("destroyed anchor releases",grapples[char]==nil)
-- player hit: no anchor, original behavior
local g8=mk() local tgtroot={Position=V(30,10,0)} local model={FindFirstChild=function() return tgtroot end}
chk("hooked player: no anchor (original)",g8(pr,V(30,10,0),V(0,1,0),model,P)==true and grapples[char].anchor==nil)
-- 4-arg legacy callers unchanged
local g9=mk() chk("legacy call without part: no anchor",g9(pr,V(20,10,0),V(0,1,0),nil)==true and grapples[char].anchor==nil)
-- death
local g10=mk() local P7=part() g10(pr,V(20,10,0),V(0,1,0),nil,P7) hum.Health=0 hbfn() chk("death releases the hook",grapples[char]==nil) hum.Health=100
-- normal expiry still ends
clock=100 hbfn() chk("expiry unchanged",grapples[char]==nil)
print("pass",pass,"fail",fail)
