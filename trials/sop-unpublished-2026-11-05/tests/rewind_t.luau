local l=require("@lune/luau") local fs=require("@lune/fs")
for _,f in {"server.lua","core.lua"} do assert(pcall(l.compile,fs.readFile("/tmp/rec/rewind/"..f)),f) end
local src=fs.readFile("/tmp/rec/rewind/server.lua")
local s=src:find("local function rwUnsafe",1,true) local e=src:find("local rewinding = setmetatable",1,true)
local code=src:sub(s,e-1)
local V V=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X^2+t.Y^2+t.Z^2) end end,__add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,__sub=function(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end}) end
local Vec={new=V}
local WS={}
local function part(attrs,parent) local t={attrs=attrs or {},Parent=parent or WS} t.GetAttribute=function(s,k) return s.attrs[k] end return t end
local trail={}
local clock=100
local Core={}
local supports={} -- support -> resolved world pos or nil
Core.resolveSupport=function(b) return supports[b] end
local hitInst=nil local groundOK=true local groundCalls={}
Core.groundAt=function(cast,p) table.insert(groundCalls,p) if groundOK==false then return nil end if type(groundOK)=="function" then return groundOK(p) end return p,{Instance=hitInst,Material="Grass"} end
local MV={}
local ceilingRay=false local fighters={}
MV.fighters=function() return fighters end
local fn=l.load("local Core,Workspace,castFn,Vector3,trail,now,MV,ipairs,Enum,Players=...\n"..code.."\nreturn rwUnsafe,rwResolve")
local unsafe,resolve0=fn(Core,WS,function() return function(o,d) return ceilingRay and {Position=o} or nil end end,Vec,trail,function() return clock end,MV,ipairs,{Material={Water="Water"}},{})
local function resolve(e,c) return resolve0(e,c or {}) end
local pass,fail=0,0 local function chk(n,c) if c then pass+=1 else fail+=1 print("FAIL",n) end end
local P=part() local sup={part=P}
supports[sup]=V(50,10,0)
chk("bound support follows moved pillar",resolve({pos=V(0,10,0),support=sup}).X==50)
P.attrs.SOPCollapsing=true chk("crumbling pillar refused",resolve({pos=V(0,10,0),support=sup})==nil) P.attrs.SOPCollapsing=nil
P.attrs.SOPCollapsed=true chk("collapsed refused",resolve({pos=V(0,10,0),support=sup})==nil) P.attrs.SOPCollapsed=nil
supports[sup]=nil
chk("invalid bound support: stale world point used ONLY if it independently lands safely",resolve({pos=V(0,10,0),support=sup})~=nil)
local P2=part({SOPCollapsed=true}) hitInst=P2 chk("stale fallback onto a collapsed pillar refused",resolve({pos=V(0,10,0),support=sup})==nil) hitInst=nil
hitInst={Material="x",attrs={},Parent=WS,GetAttribute=function() return nil end} chk("stale fallback onto a safe part allowed",resolve({pos=V(0,10,0),support=sup})~=nil) hitInst=nil
supports[sup]=V(50,10,0)
chk("unbound entry keeps original world-coordinate behavior",resolve({pos=V(7,10,0)}).X==7)
groundOK=false chk("no ground under resolved point refused",resolve({pos=V(0,10,0),support=sup})==nil) groundOK=true
-- rewindSpot ordering
local T={back=3,minBack=1}
local e1={t=90,pos=V(1,10,0),support=sup} local e2={t=96,pos=V(2,10,0),support=sup} local e3={t=99.5,pos=V(3,10,0)}
-- re-extract rewindSpot through MV table in chunk: chunk defines function MV.rewindSpot
local char={} trail[char]={e1,e2,e3}
local g,entry=MV.rewindSpot(char,T,100) chk("picks newest spot >= back s old",entry==e2 and g.X==50)
P.attrs.SOPCollapsed=true local g2,en2=MV.rewindSpot(char,T,100) chk("skips refused pillar entries, none left -> nil",g2==nil) P.attrs.SOPCollapsed=nil
trail[char]={e1,e3} P.attrs.SOPCollapsed=true local g3=MV.rewindSpot(char,T,100) chk("older collapsed, newest too recent -> nil",g3==nil) P.attrs.SOPCollapsed=nil
trail[char]={ {t=90,pos=V(9,10,0)}, e2 } P.attrs.SOPCollapsed=true local g4,en4=MV.rewindSpot(char,T,100) chk("falls back to an older unbound spot that still stands",en4 and en4.pos.X==9) P.attrs.SOPCollapsed=nil
trail[char]={} chk("no history -> nil",MV.rewindSpot(char,T,100)==nil)
-- completion re-resolve: spot valid at windup but pillar crumbles during whirr
trail[char]={e2} local gx,ent=MV.rewindSpot(char,T,100) chk("valid at windup",gx~=nil) P.attrs.SOPCollapsing=true chk("re-resolve at completion refuses crumbling pillar",MV.rewindResolve(ent)==nil) P.attrs.SOPCollapsing=nil
-- clearance / occupancy
supports[sup]=V(50,10,0) ceilingRay=true chk("no headroom refused",resolve({pos=V(0,10,0),support=sup})==nil) ceilingRay=false
fighters={{char={},root=nil}}
local other={FindFirstChild=function() return {Position=V(50,13,0)} end}
fighters={{char=other}} chk("somebody standing at the destination refused",resolve({pos=V(0,10,0),support=sup},{})==nil)
local me={FindFirstChild=function() return {Position=V(50,13,0)} end}
fighters={{char=me}} chk("own body does not block",resolve({pos=V(0,10,0),support=sup},me)~=nil) fighters={}
print("pass",pass,"fail",fail)
