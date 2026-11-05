local l=require("@lune/luau") local fs=require("@lune/fs")
assert(pcall(l.compile,fs.readFile("/tmp/rec/buoy/buoy.lua")))
local src=fs.readFile("/tmp/rec/buoy/buoy.lua")
local s=src:find("-- OFFLINE TRIAL (Life Buoy)",1,true) local e=src:find("local function startSave",1,true)
local code=src:sub(s,e-1)
local V V=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X^2+t.Z^2) end if k=="Unit" then local m=math.sqrt(t.X^2+t.Z^2) return V(t.X/m,t.Y,t.Z/m) end end,__add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,__sub=function(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,__mul=function(a,k) return V(a.X*k,a.Y*k,a.Z*k) end}) end
local world={} -- function(p) -> {Position=,Normal=,Instance=,Material=} or nil, keyed by rounded x
local WS={}
local ceiling=false
function WS:Raycast(o,d,params) if d.Y>0 then return ceiling and {Position=o} or nil end return world(o) end
local Enum={Material={Water="Water",Grass="Grass"}}
local function inst(name,attrs,cls,parent) local t={Name=name,attrs=attrs or {},Parent=parent,cls=cls or "Part"} t.GetAttribute=function(s,k) return s.attrs[k] end t.IsA=function(s,c) return s.cls==c or (c=="BasePart" and s.cls=="Part") end return t end
local PILLAR=inst("Pillar",{}, "Model", WS)
local function mk(p,attrs) local top=inst("Top",{},"Part",p) return top end
local CI={}
local function flat(v) return V(v.X,0,v.Z) end
local others={}
local CombatUtil={inRadius=function(c,ex,r) local o={} for _,e in others do if e.model~=ex and math.sqrt((e.root.Position.X-c.X)^2+(e.root.Position.Z-c.Z)^2)<=r then table.insert(o,e) end end return o end}
local fn=l.load("local Workspace,Vector3,Enum,rayParams,CI,flat,ipairs,math,CombatUtil=...\n"..code.."\nreturn unsafeSurface,safeFloorAt,lastSpotNow,rescueSpot")
local unsafe,safe,lastNow,rescue=fn(WS,{new=V},Enum,function() return {} end,CI,flat,ipairs,math,CombatUtil)
local pass,fail=0,0 local function chk(n,c) if c then pass+=1 else fail+=1 print("FAIL",n) end end
local top=mk(PILLAR) 
chk("normal pillar safe",not unsafe(top,"Grass"))
chk("water unsafe",unsafe(top,"Water"))
local ter=inst("Terrain",{},"Terrain",WS) chk("terrain unsafe",unsafe(ter,"Grass"))
PILLAR.attrs.SOPCollapsing=true chk("crumbling pillar unsafe",unsafe(top,"Grass"))
PILLAR.attrs.SOPCollapsing=nil PILLAR.attrs.SOPCollapsed=true chk("collapsed pillar unsafe",unsafe(top,"Grass")) PILLAR.attrs.SOPCollapsed=nil
local nilInst chk("nil instance not unsafe",not unsafe(nil,"Grass"))
world=function(o) return {Position=V(o.X,5,o.Z),Normal=V(0,1,0),Instance=top,Material="Grass"} end
chk("safe floor returns position",safe(V(0,50,0),30,60)~=nil)
PILLAR.attrs.SOPCollapsing=true chk("floor on crumbling pillar refused",safe(V(0,50,0),30,60)==nil) PILLAR.attrs.SOPCollapsing=nil
world=function(o) return {Position=V(o.X,5,o.Z),Normal=V(0,0.3,0),Instance=top,Material="Grass"} end chk("steep refused",safe(V(0,50,0),30,60)==nil)
world=function(o) return {Position=V(o.X,0,o.Z),Normal=V(0,1,0),Instance=top,Material="Water"} end chk("water surface refused",safe(V(0,50,0),30,60)==nil)
-- support-local
local part={Parent=WS,CanCollide=true,CFrame={UpVector={Y=1},PointToWorldSpace=function(_,lp) return V(lp.X+100,lp.Y,lp.Z) end}}
part.IsDescendantOf=function() return true end part.IsA=function() return true end
chk("lastSpotNow follows moved pillar",lastNow({lastPart=part,lastLocal=V(1,2,3)}).X==101)
part.CanCollide=false chk("non-collide support refused",lastNow({lastPart=part,lastLocal=V(1,2,3)})==nil) part.CanCollide=true
part.CFrame.UpVector={Y=0.1} chk("tilted-over support refused",lastNow({lastPart=part,lastLocal=V(1,2,3)})==nil) part.CFrame.UpVector={Y=1}
part.Parent=nil part.IsDescendantOf=function() return false end chk("destroyed support refused",lastNow({lastPart=part,lastLocal=V(1,2,3)})==nil)
part.Parent=WS part.IsDescendantOf=function() return true end
chk("no part -> nil",lastNow({})==nil)
-- rescue ordering: moved pillar spot first; then stale last; collapsed refused falls to ring search
world=function(o) if o.Y>=5.5 and o.Y<=7 and o.__up then end return {Position=V(o.X,5,o.Z),Normal=V(0,1,0),Instance=top,Material="Grass"} end
local T={search=42}
local r1=rescue({lastPart=part,lastLocal=V(1,5,0),last=V(0,5,0)},V(50,-20,0),T)
chk("rescue prefers the pillar's CURRENT spot",r1 and r1.X>90)
local r2=rescue({last=V(0,5,0)},V(50,-20,0),T) chk("rescue falls back to last world spot",r2 and math.abs(r2.X)<4)
PILLAR.attrs.SOPCollapsed=true local r3=rescue({last=V(0,5,0)},V(50,-20,0),T) chk("everything unsafe -> no rescue (refuse)",r3==nil) PILLAR.attrs.SOPCollapsed=nil
-- clearance / occupancy
ceiling=true local rc=rescue({last=V(0,5,0)},V(50,-20,0),T) chk("no headroom anywhere -> no rescue",rc==nil) ceiling=false
local selfChar={} local root={Parent=selfChar,Position=V(50,-20,0)}
others={{model={},root={Position=V(0,8,0)}}} local ro=rescue({root=root,last=V(0,5,0)},V(50,-20,0),T)
chk("occupied last spot skipped, ring search lands elsewhere",ro and math.abs(ro.X)>2.5)
others={{model=selfChar,root={Position=V(0,8,0)}}} local rs=rescue({root=root,last=V(0,5,0)},V(50,-20,0),T)
chk("own body at the spot does not block",rs and math.abs(rs.X)<4)
others={}
print("pass",pass,"fail",fail)
