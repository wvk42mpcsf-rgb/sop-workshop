local l=require("@lune/luau") local fs=require("@lune/fs")
for _,f in {"handler.lua","defs.lua"} do assert(pcall(l.compile,fs.readFile("/tmp/s/"..f)),f) end
local src=fs.readFile("/tmp/t/handler.lua")
local s=src:find("local slamAirborne\ndo",1,true) local e=src:find("-- OFFLINE TRIAL (Tide Wave): ONE shared",1,true)
local code=src:sub(s,e-1)
local rays,filter
local hits={} -- per-ray-index result
local idx=0
local Workspace={Raycast=function(_,o,d) idx+=1 return hits[idx] end}
local others={{model="other1"},{model="bot1"}}
local CombatUtil={getTargets=function() return others end}
local RP={new=function() local t={} return t end}
local fn=l.load("local Enum,projFolder,RaycastParams,Vector3,Workspace,CombatUtil=...\n"..code.."\nreturn slamAirborne")(
 {Material={Air="Air"},RaycastFilterType={Exclude=1},HumanoidStateType={Jumping="J",Freefall="F",Running="R"}},"proj",RP,{new=function(x,y,z) return {} end},Workspace,CombatUtil)
local pass,fail=0,0
local function chk(n,c) if c then pass+=1 else fail+=1 print("FAIL",n) end end
local function mk(floor,y,state,hip) return {model="me",hum={FloorMaterial=floor,HipHeight=hip or 2,Health=100,GetState=function() return state end},root={Parent=true,Size={Y=2},Position=setmetatable({Y=y},{__add=function(a,b) return a end})}} end
local function ray(y,ny,cc) return {Instance={CanCollide=cc~=false},Position={Y=y},Normal={Y=ny or 1}} end
local function run(u,hs) hits=hs idx=0 return fn(u,2.5) end
-- stand=3, threshold 5.5
chk("standing",not run(mk("Grass",13,"R"),{ray(10)}))
chk("jump peak",run(mk("Air",20,"J"),{ray(10)}))
chk("falling counts",run(mk("Air",20,"F"),{ray(10)}))
chk("hop 1 stud",not run(mk("Air",14,"J"),{ray(10)}))
chk("boundary under",not run(mk("Air",15.4,"J"),{ray(10)})) chk("boundary over",run(mk("Air",15.6,"J"),{ray(10)}))
chk("transient Air while Running stays hit",not run(mk("Air",20,"R"),{ray(10)}))
chk("no support: hittable",not run(mk("Air",20,"J"),{}))
chk("edge: center misses, foot ray finds",run(mk("Air",20,"J"),{nil,nil,ray(10)}))
chk("steep support ignored",not run(mk("Air",20,"J"),{ray(10,0.2)}))
chk("non-collide ignored",not run(mk("Air",20,"J"),{ray(10,1,false)}))
chk("highest support wins (ledge under foot)",not run(mk("Air",15,"J"),{ray(2),ray(10)}))
chk("high pillar own support",not run(mk("Grass",103,"R"),{ray(100)})) chk("jump over high pillar",run(mk("Air",110,"J"),{ray(100)}))
chk("dead",not fn({model="x",hum={FloorMaterial="Air",HipHeight=2,Health=0,GetState=function() return "J" end},root={Parent=true,Size={Y=2},Position=setmetatable({Y=20},{__add=function(a) return a end})}},2.5))
-- filter captures others/projectiles
local seen
local RP2={new=function() local t={} setmetatable(t,{__newindex=function(tb,k,v) rawset(tb,k,v) if k=="FilterDescendantsInstances" then seen=v end end}) return t end}
local fn2=l.load("local Enum,projFolder,RaycastParams,Vector3,Workspace,CombatUtil=...\n"..code.."\nreturn slamAirborne")(
 {Material={Air="Air"},RaycastFilterType={Exclude=1},HumanoidStateType={Jumping="J",Freefall="F"}},"proj",RP2,{new=function() return {} end},Workspace,CombatUtil)
idx=0 hits={ray(10)} fn2(mk("Air",20,"J"),2.5)
local set={} for _,v in seen do set[v]=true end
chk("filter excludes self, proj, others, bots",set.me and set.proj and set.other1 and set.bot1)
print("pass",pass,"fail",fail)
