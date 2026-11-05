local l=require("@lune/luau") local fs=require("@lune/fs")
local src=fs.readFile("/tmp/h/handler.lua")
local s=src:find("-- OFFLINE TRIAL (Swap Blaster)",1,true) local e=src:find("\nend\n",src:find("return ok(myPos)",s,true),true)+4
local code=src:sub(s,e)
local ray -- set per test
local WS={Raycast=function(_,o,d,p) return ray and ray(o,d,p) end}
local function V(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end}) end
local I={} 
local f=l.load("local Workspace,RaycastParams,Enum,WATER_Y,ItemHandler,Vector3=...\n"..code.."\nreturn ItemHandler.swapSafe")(WS,{new=function() return {} end},{RaycastFilterType={Exclude=1}},-1,I,{new=V})
local p,fl=0,0 local function chk(n,c) if c then p+=1 else fl+=1 print("FAIL",n) end end
ray=nil chk("dry open both",f("a","b",V(0,10,0),V(5,12,0))==true)
chk("my spot in water",f("a","b",V(0,0,0),V(5,12,0))==false)
chk("their spot under water",f("a","b",V(0,10,0),V(5,-5,0))==false)
chk("boundary y=2 ok",f("a","b",V(0,2,0),V(5,12,0))==true)
chk("boundary y=1.9 refuse",f("a","b",V(0,1.9,0),V(5,12,0))==false)
ray=function(o) if o.X==5 then return {Instance=1} end end
chk("ceiling over their spot",f("a","b",V(0,10,0),V(5,12,0))==false)
chk("ceiling over mine",f("a","b",V(5,10,0),V(0,12,0))==false)
local seen ray=function(o,d,p) seen=p.FilterDescendantsInstances return nil end f("a","b",V(0,10,0),V(5,12,0))
chk("both fighters excluded",seen and seen[1]=="a" and seen[2]=="b")
print("pass",p,"fail",fl)
