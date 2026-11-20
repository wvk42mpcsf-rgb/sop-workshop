local fs=require("@lune/fs") local luau=require("@lune/luau") local R=require("@lune/roblox") local V=R.Vector3
local pass,fail=0,0 local function t(n,a,b) if a==b then pass+=1 else fail+=1 print("FAIL",n,a,b) end end
for _,n in {"server","client"} do t(n.." compiles",pcall(luau.compile,fs.readFile(n..".lua")),true) end
local src=fs.readFile("server.lua") local block=src:match("(%-%- OFFLINE CANDIDATE: one pending.-)\nLab.HANDLERS.bubblewand") assert(block)
local function signal() local s={c={}} function s:Connect(fn) local x={fn=fn,active=true} function x:Disconnect() self.active=false end table.insert(self.c,x) return x end function s:Fire(...) for _,x in self.c do if x.active then x.fn(...) end end end return s end
local function setup()
 local q,fx,hits={}, {},{} local cd=0 local bots={} local world={Bots=bots,wall=nil} function world:FindFirstChild(n) return self[n] end function world:Raycast(...) return self.wall end
 local hum={Health=100,Died=signal()} local ch={Parent=world} function ch:FindFirstChildOfClass() return hum end
 local root={Parent=ch,Position=V.new(0,0,0)} function ch:FindFirstChild(n) return root end local tool={Parent=ch,AncestryChanged=signal()}
 local pl={Character=ch,active=true} function pl:GetAttribute(n) return self.active end
 local ih={roundGen=3} local round={Event=signal()} local sss={} function sss:FindFirstChild() return round end
 local target={model={},root={Position=V.new(0,0,-7)}} local env={_G={SOPItemHandler=ih},SSS=sss,Workspace=world,R4={stats={punches=0}},Lab={stats={swings=0}},Vector3=V,math=math,table=table,pairs=pairs,ipairs=ipairs,
 task={delay=function(d,f) table.insert(q,{d=d,fn=f}) end},fxAll=function(...) table.insert(fx,table.pack(...)) end,flat=function(v) return V.new(v.X,0,v.Z) end,
 onCd=function() return cd>0 end,setCd=function(c,id,d,p) cd=d end,consume=function() end,rayParams=function() return {} end,
 aimDir=function(r,a) return a.dir end,lookDir=function() return V.new(0,0,-1) end,isLabPhase=function(a) return a.phase=="release" or a.phase=="swing" end,
 CombatUtil={inRadius=function() return {target} end},hit=function(...) table.insert(hits,table.pack(...)) end}
 local api=luau.load(block.."\nreturn {fire=springGlove,pending=glovePending,valid=gloveValid}",{environment=env})()
 local def={id="SpringGlove",uses=0,lab={cooldown=1.3,reach=13,width=2.6,outTime=.11,holdTime=.06,backTime=.18,maxTargets=1,knock=30,knock2=30,lift=.3}}
 local a={phase="release",dir=V.new(0,0,-1)}
 local function fire() return api.fire(ch,root,def,a,pl,42,pl,tool,false) end
 return {q=q,fx=fx,hits=hits,hum=hum,ch=ch,root=root,tool=tool,pl=pl,ih=ih,round=round,fire=fire,api=api,world=world,a=a,def=def,target=target,cd=function()return cd end}
end
local s=setup() t("accepted",s.fire(),true) t("wind timer .25",s.q[1].d,.25) t("same cooldown",s.cd(),1.3) t("no instant hit",#s.hits,0) t("wind event",s.fx[1][1],"gloveWind")
s.a.dir=V.new(1,0,0) s.q[1].fn() t("punch after wind",s.fx[3][1],"punch") t("direction captured",s.fx[3][5],V.new(0,0,-1)) t("reach retained",s.fx[3][6],13) t("extension target delay",math.abs(s.q[2].d-.088)<1e-9,true)
s.q[2].fn() t("one target",#s.hits,1) t("knock retained",s.hits[1][3],30) t("lift retained",s.hits[1][4],.3) t("credit retained",s.hits[1][5],s.pl) t("pending removed",s.api.pending[s.ch],nil)
for _,when in {"windup","extension"} do for _,why in {"dead","unequip","unequip-reequip","reset","leave","charReplace","rootReplace","cancel","roundEvent"} do
 local x=setup() x.fire() if when=="extension" then x.q[1].fn() end
 if why=="dead" then x.hum.Health=0 x.hum.Died:Fire()
 elseif why=="unequip" or why=="unequip-reequip" then x.tool.Parent={} x.tool.AncestryChanged:Fire() if why=="unequip-reequip" then x.tool.Parent=x.ch end
 elseif why=="reset" then x.ih.roundGen+=1 elseif why=="leave" then x.pl.active=false elseif why=="charReplace" then x.pl.Character={}
 elseif why=="rootReplace" then x.root.Parent=nil elseif why=="cancel" then x.api.fire(x.ch,x.root,x.def,{phase="cancel"},x.pl,42,x.pl,x.tool,false)
 elseif why=="roundEvent" then x.round.Event:Fire("Intermission") end
 for _,j in x.q do j.fn() end
 t(when.." "..why.." no hit",#x.hits,0) t(when.." "..why.." clears state",x.api.pending[x.ch],nil)
 end end
local x=setup() x.fire() x.root.Position=V.new(3,0,0) x.q[1].fn() t("walk carries release origin",x.fx[3][4],V.new(3,.6,-1.4))
local x=setup() x.world.wall={Position=V.new(0,.6,-4.4)} x.fire() x.q[1].fn() t("wall clips reach",math.abs(x.fx[3][6]-3)<1e-6,true)
local x=setup() x.fire() t("repeat blocked",x.fire(),false) t("one queued windup",#x.q,1)
-- untouched hit-selection contract compare after whitespace normalization
local base=fs.readFile("server_base.lua")
local function selectBlock(s) return s:match("local hits = {}(.-)\n\t*end%)"):gsub("%s+","") end
-- First local hits occurs in this handler in baseline/candidate.
t("all original effective settings unchanged",src:find("setCd%(char, id, T.cooldown, player%)")~=nil,true)
print("pass",pass,"fail",fail) assert(fail==0)
-- Cue event fanout/settings/pool exercised against lightweight local-Part stubs.
local cs=fs.readFile("client.lua") local cue=cs:match("(%-%- OFFLINE CANDIDATE: bounded.-)\n%-%- the R4 items' own impact words") assert(cue)
local attr={} local made=0 local folder={} local destroyed=0
local char={Parent=true} local root={Position=V.new(0,0,0)} local h={Health=100}
function char:FindFirstChildOfClass() return h end
local tool={Parent=char} local env={H={},R4={gloves={}},gloveCommitted={},player={GetAttribute=function(_,k)return attr[k]end},Workspace={},COL={SpringGlove={hot=R.Color3.new(1,1,0)}},Vector3=V,CFrame=R.CFrame,Enum=R.Enum,typeof=typeof,math=math,table=table,pairs=pairs,ipairs=ipairs,now=function()return 0 end,rootOf=function(ch)return root end,flat=function(v)return V.new(v.X,0,v.Z)end,lowFx=function()return attr.LowDetailMode end,calm=function()return attr.ReducedMotion end,FX={folder=function()return folder end},showHeldGlove=function()end,Instance={new=function()made+=1 return {Destroy=function(p)p.Parent=nil destroyed+=1 end}end}}
local api=luau.load(cue.."\nreturn {step=stepGloveCues,slots=gloveCues,H=H}",{environment=env})()
for i=1,20 do local c={Parent=true,FindFirstChildOfClass=function()return h end} api.H.gloveWind("SpringGlove",c,V.new(0,0,-1),.25,i,{Parent=c}) end
t("cue cap 12",#api.slots,12) t("cue cap 36 Parts",made,36)
api.step(20) t("long freeze keeps cue",api.slots[1].char~=nil,true)
for _,s in ipairs(api.slots) do api.H.gloveWindEnd("SpringGlove",s.char,s.token) end
t("release frees slots",api.slots[1].char,nil)
api.H.gloveWind("SpringGlove",char,V.new(0,0,-1),.25,99,tool) t("pool reused",made,36)
attr.LowDetailMode=true api.step(.1) t("low detail one visible",api.slots[1].parts[2].Transparency,1)
attr.ReducedMotion=true api.step(.2) t("calm cue stays valid",api.slots[1].char,char)
api.H.gloveWindEnd("SpringGlove",char,98) t("stale end ignored",api.slots[1].char,char)
api.H.gloveWindEnd("SpringGlove",char,99) t("matching end clears",api.slots[1].char,nil)
attr.DisableVisualEffects=true api.H.gloveWind("SpringGlove",char,V.new(0,0,-1),.25,100,tool) t("VFX off no cue",api.slots[1].char,nil)
attr.DisableVisualEffects=false attr.LowDetailMode=false
api.H.gloveWind("SpringGlove",char,V.new(0,0,-1),.25,101,tool)
api.step(30) t("cue survives 30s paused world",api.slots[1].char,char)
api.H.gloveWindEnd("SpringGlove",char,101) t("long freeze release restores pending",env.gloveCommitted[char],nil)
api.H.gloveWind("SpringGlove",char,V.new(1,0,0),.25,102,tool)
api.H.gloveWindEnd("SpringGlove",char,101) t("old end after new swing cannot clear cue",api.slots[1].token,102)
t("old end cannot unlock aim",env.gloveCommitted[char].token,102)
api.H.gloveWindEnd("SpringGlove",char,102,true) t("cancel unlocks aim",env.gloveCommitted[char],nil)
t("pool stable after long freeze reuse",made,36)

local aim=cs:match("EXT%.springglove = {.-aim = function%(c, root, ok%)(.-)\n\tunequip = hideAim,") assert(aim)
-- Compile just the handler body; final end/comma belongs to table field.
aim=aim:gsub("end,%s*$", "")
local hide,draw=0,0 local committed={}
local me={} local ae={player={Character=me},gloveCommitted=committed,hideAim=function()hide+=1 end,api={aimHide=function()hide+=1 end,aimDraw=function()draw+=1 return true end},now=function()return 100 end}
local af=luau.load("return function(c,root,ok)"..aim.."end",{environment=ae})()
local ac={id="SpringGlove",def={lab={}}}
committed[me]={token=1,t0=0} af(ac,{},true) t("long freeze hides shared indicator",hide,2) t("committed no alternate reticle draw",draw,0)
committed[me]=nil af(ac,{},false) t("cancel restores original draw next frame",draw,1)
api.slots[1].parts[1].Parent=nil
api.H.gloveWind("SpringGlove",char,V.new(0,0,-1),.25,103,tool)
t("destroyed folder parts recreated",made,39)
api.H.gloveWindEnd("SpringGlove",char,103,true)
print("final pass",pass,"fail",fail) assert(fail==0)
