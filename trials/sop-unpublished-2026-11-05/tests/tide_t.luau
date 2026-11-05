local l=require("@lune/luau") local fs=require("@lune/fs")
for _,f in {"handler.lua","extra.lua","slam_defs.lua"} do assert(pcall(l.compile,fs.readFile("/tmp/t/"..f)),f) end
local src=fs.readFile("/tmp/t/handler.lua")
local s=src:find("local tideStart\ndo",1,true) local e=src:find("local function castParams",1,true)
local code=src:sub(s,e-1)
code=code:gsub("%s+$","") code=code:sub(1,#code-3).."\nTEST_STATS=function() return #tideCrests,tideRunning end\nend\n"
local V V=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__index=function(t,k) if k=='Magnitude' then return math.sqrt(t.X^2+t.Y^2+t.Z^2) end end,__add=function(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,__sub=function(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end}) end
local T=0 local hook local hbWaits=0 local targetsCalls=0
local osx={clock=function() return T end}
local RunService={Heartbeat={Wait=function() hbWaits+=1 T+=0.05 if hook then hook(T) end return 0.05 end}}
local task={spawn=function(f) f() end}
local ents={} local air={} local prot={} local events,pushes={},{}
local gen_ev={}
local ServerScriptService={FindFirstChild=function() return {Event={Connect=function(_,f) gen_ev.f=f end}} end}
local game={GetService=function() return ServerScriptService end}
local CombatUtil={getTargets=function(ex) targetsCalls+=1 local o={} for _,e in ents do if e.model~=ex then table.insert(o,e) end end return o end,isProtected=function(m) return prot[m] end,onShieldBlock=function() table.insert(events,"shieldcb") end}
local fxEvent={FireAllClients=function(_,k) table.insert(events,k) end}
local function ent(n,x,y,hp) return {model=n,hum={Health=hp or 100},root={Parent=true,model=n,Position=V(x,y or 0,0)}} end
local IH={} local WCs=nil
local function mkenv()
 return l.load("local os,RunService,task,game,CombatUtil,fxEvent,Vector3,push,slamAirborne,table,math,ipairs,pcall,warn,tostring,ItemHandler,rawget,_G=...\nlocal TEST_STATS\n"..code.."\nreturn tideStart,function() local a=TEST_STATS() return a end,function() local _,b=TEST_STATS() return b end")(
  osx,RunService,task,game,CombatUtil,fxEvent,{new=V},function(r,dir,p,lf) table.insert(pushes,r.model) end,function(e) return air[e.model] end,table,math,ipairs,pcall,print,tostring,IH,function(g,k) return WCs end,{})
end
local start,count,running
local function fresh() events,pushes={},{} T=0 hook=nil hbWaits=0 targetsCalls=0 start,count,running=mkenv() end
local pass,fail=0,0 local function chk(n,c) if c then pass+=1 else fail+=1 print("FAIL",n) end end
local function G() return start,count,running end
local def={travel=true,travelDur=.45,range=14,maxTargets=8,knock=30,lift=.5,heavy=true,groundOnly=true}
local char={Parent=true}
local function go(d,extra) return start(d or def,char,V(0,0,0),V(0,0,-1),"TideWave","k",1) end
fresh() ents={ent("a",3),ent("b",9),ent("far",13.5),ent("out",30)} air={} prot={}
chk("started",go()) chk("all inside hit once outside not",#pushes==3 and not table.find(pushes,"out")) chk("loop ended",count()==0 and not running())
fresh() def.maxTargets=2 ents={ent("a",3),ent("b",9),ent("c",11)} go() chk("cap2 nearest first",#pushes==2 and pushes[1]=="a" and pushes[2]=="b") def.maxTargets=8
-- stall: scheduler stall (one huge tick) still hits via crossing, nobody skipped
fresh() ents={ent("a",3),ent("b",9),ent("c",13)} RunService.Heartbeat.Wait=function() hbWaits+=1 T+=0.6 return .6 end go() chk("stall: crossing sweep hits all",#pushes==3)
RunService.Heartbeat.Wait=function() hbWaits+=1 T+=0.05 if hook then hook(T) end return 0.05 end
-- high speed runner inward and outward
fresh() ents={ent("fast",30)} hook=function(t) ents[1].root.Position=V(math.max(30-90*t,0),0,0) end go() chk("fast inward target crossing detected",#pushes==1)
fresh() ents={ent("late",30)} hook=function(t) if t>0.4 then ents[1].root.Position=V(4,0,0) end end go() chk("teleport behind crest (>100 studs/s) not hit",#pushes==0)
-- documented: a fast runner can outrun the slowing crest at end of range
fresh() ents={ent("run",12)} hook=function(t) ents[1].root.Position=V(12+60*t,0,0) end go() chk("fast runner may escape (documented)",#pushes==0)
fresh() ents={ent("spawn",3)} local later=false ents={ent("x",30)} hook=function(t) if t>0.3 and not later then later=true table.insert(ents,ent("newcomer",3)) end end go() chk("targets added after release (no initial dist) not hit",not table.find(pushes,"newcomer"))
-- hop, prot
fresh() ents={ent("hop",3),ent("b",9),ent("c",11)} air={hop=true} def.maxTargets=2 go() chk("hop skipped no slot",not table.find(pushes,"hop") and #pushes==2) air={}
fresh() prot={p=true} ents={ent("p",3),ent("b",9),ent("c",11)} go() chk("block uses slot",not table.find(pushes,"p") and #pushes==1 and table.find(events,"block") and table.find(events,"shieldcb")) prot={} def.maxTargets=8
-- cancellation
fresh() ents={ent("a",3),ent("b",12)} hook=function(t) if t>0.1 then char.Parent=nil end end go() chk("caster removed stops later hits",#pushes==1) char.Parent=true
fresh() ents={ent("a",3),ent("b",12)} hook=function(t) if t>0.1 and gen_ev.f then gen_ev.f("RoundStart") end end go() chk("round reset clears waves",#pushes==1 and count()==0)
-- cap + shared query + cleanup
fresh() ents={ent("z",200)} local started=0 hook=nil
RunService.Heartbeat.Wait=function() T+=0.05 hbWaits+=1 return .05 end
local ok=true for i=1,6 do ok=ok and go() end
-- all six start inside first spawn loop (blocking stub), so test cap by freezing time: use non-running loop
chk("sequential waves complete and loop ends",count()==0)
-- budget: reserve refuses before consumption
fresh() task.spawn=function(f) end ents={ent("z",200)}
local rs={} for i=1,7 do table.insert(rs,IH.tideReserve()) end
chk("7th reserve refused (nothing spent), 6 accepted",rs[6]==true and rs[7]==false)
IH.tideRelease() chk("release frees a slot",IH.tideReserve()==true)
for i=1,6 do IH.tideRelease() end
fresh() task.spawn=function(f) end ents={ent("z",200)} for i=1,3 do IH.tideReserve() end
for i=1,3 do IH.tideRelease() go() end chk("reserve->start moves pending into crest, cap counts both",count()==3 and (function() local n=0 for i=1,10 do if IH.tideReserve() then n+=1 end end return n==3 end)())
for i=1,10 do IH.tideRelease() end
task.spawn=function(f) f() end
-- one shared query per tick
fresh() local pending task.spawn=function(f) pending=f end ents={ent("z",200)} for i=1,6 do IH.tideReserve() IH.tideRelease() go() end targetsCalls=0 pending() chk("one shared query per tick (<=11 ticks) and loop ends",targetsCalls<=11 and hbWaits<=11 and count()==0) task.spawn=function(f) f() end
-- world clock
fresh() ents={ent("far",12)} WCs={heldSince=function(t0) return T end} local hb=0 RunService.Heartbeat.Wait=function() hb+=1 T+=0.05 if hb>40 then char.Parent=nil end return 0.05 end go()
chk("fully frozen world time: crest never advances",#pushes==0) WCs=nil char.Parent=true
RunService.Heartbeat.Wait=function() hbWaits+=1 T+=0.05 if hook then hook(T) end return 0.05 end
-- swept: in and back out within one tick still hit
fresh() ents={ent("dip",20)} local calls=0 hook=function(t) calls+=1 end
local orig=ents[1].root
-- segment from far to far passing through the disc between ticks: emulate by positions on alternate ticks
local seq={20,-2.5,20}
-- (positions sampled at ticks only; a straight segment 20 -> -2.5 passes through the disc)
fresh() ents={ent("dip",9)} hook=function(t) if t<0.06 then ents[1].root.Position=V(3.6,0,0) end end go() chk("fast inward segment within speed limit hit",#pushes==1)
fresh() ents={ent("cross",20)} RunService.Heartbeat.Wait=function() hbWaits+=1 T+=0.6 ents[1].root.Position=V(-20,0,0) return .6 end go() chk("stalled tick: target crossing THROUGH the disc and out the far side is hit by the segment test",#pushes==1)
RunService.Heartbeat.Wait=function() hbWaits+=1 T+=0.05 if hook then hook(T) end return 0.05 end
-- documented limit: a path that dips in and returns out between the same two samples with matching endpoints
fresh() ents={ent("dip2",20)} hook=function(t) end go() chk("static far target untouched",#pushes==0)
print("pass",pass,"fail",fail)
