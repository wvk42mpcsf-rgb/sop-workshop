local fs=require("@lune/fs") local l=require("@lune/luau") local r=require("@lune/roblox")
local V,C=r.Vector3,r.CFrame local pass,fail=0,0
local function t(n,a,b) if a==b then pass+=1 else fail+=1 print("FAIL",n,a,b) end end
for _,f in {"core.lua","server.lua","client.lua","defs.lua"} do t(f.." compile",pcall(l.compile,fs.readFile(f)),true) end
local core=l.load(fs.readFile("core.lua"),{environment={Vector3=V,CFrame=C,math=math,typeof=typeof,Enum=r.Enum,ipairs=ipairs,pairs=pairs,table=table}})()
local world=r.Instance.new("Folder") local p=r.Instance.new("Part") p.Anchored=true p.CanCollide=true p.Size=V.new(40,2,40) p.CFrame=C.new(0,0,0) p.Parent=world
local hit={Instance=p,Position=V.new(4,1,5),Normal=V.new(0,1,0),Material=r.Enum.Material.Plastic}
local bind=core.bindSupport(function()return hit end,V.new(4,1,5))
t("bind support",bind~=nil,true) t("resolve home",core.resolveSupport(bind,world),V.new(4,1,5))
p.CFrame=C.new(11,0,-7) t("resolve moved pillar",core.resolveSupport(bind,world),V.new(15,1,-2))
p.CFrame=C.new(11,-12,-7) t("sinking support disables route",core.resolveSupport(bind,world),nil)
p.CanCollide=false t("lost collision invalid",core.resolveSupport(bind,world),nil) p.CanCollide=true
p.CFrame=C.Angles(math.pi,0,0) t("upside down support invalid",core.resolveSupport(bind,world),nil)
p.Parent=nil t("deleted support invalid",core.resolveSupport(bind,world),nil)
t("water cannot bind",core.bindSupport(function()return {Instance=p,Position=V.zero,Normal=V.new(0,1,0),Material=r.Enum.Material.Water}end,V.zero),nil)
for _,n in {9,30,55} do local cf,len=core.routeFrame(V.zero,V.new(0,0,-n),64,8) t("gap "..n,len,n) end
t("overlong route rejects",core.routeFrame(V.zero,V.new(0,0,-70),64,8),nil)
t("large height delta rejects",core.routeFrame(V.zero,V.new(0,9,-12),64,8),nil)
t("degenerate route rejects",core.routeFrame(V.zero,V.zero,64,8),nil)
t("NaN route rejects",core.routeFrame(V.new(0/0,0,0),V.zero,64,8),nil)
local src=fs.readFile("server.lua")
local snippet=src:match('(local function bridgeRecord.-)\nMV.routeBridges=routeBridges') assert(snippet)
local model=r.Instance.new("Model") local deck=r.Instance.new("Part") deck.Name="Deck" deck.Size=V.new(4.6,.8,40) deck.CFrame=C.new(0,-.4,-20) deck.Parent=model
local wood=r.Instance.new("Part") wood.Size=V.new(5,.14,.9) wood.CFrame=C.new(0,.06,-10) wood.Parent=model
local A=r.Instance.new("Part") A.Parent=world A.CanCollide=true A.CFrame=C.new() local B=A:Clone() B.Parent=world
local ba={part=A,localPos=V.zero} local bb={part=B,localPos=V.new(0,0,-40)}
local api=l.load(snippet..'\nreturn {new=bridgeRecord,step=updateBridge}',{environment={Core=core,Workspace=world,CFrame=C,Vector3=V,ipairs=ipairs,table=table,math=math}})()
local e=api.new(model,ba,bb,{from=V.zero,to=V.new(0,0,-40)},{maxDist=56,upTol=6,downTol=8})
B.CFrame=C.new(0,0,10) t("bridge update",api.step(e),true) t("deck shrinks with gap",deck.Size.Z,30) t("deck spans midpoint",(deck.CFrame.Position-V.new(0,-.4,-15)).Magnitude<.0001,true) t("slat mapped proportionally",(wood.CFrame.Position-V.new(0,.06,-7.5)).Magnitude<.0001,true)
A.Parent=nil t("bridge fails missing endpoint",api.step(e),false)
print("pass",pass,"fail",fail) assert(fail==0)
-- Edge cases for support-local routes.
p.Parent=world p.CFrame=C.new(10,0,5)*C.Angles(0,math.pi/2,0) p.CanCollide=true
local rotated=core.resolveSupport(bind,world)
t("rotating support finite",rotated~=nil,true)
t("rotating support uses local offset",(rotated-p.CFrame:PointToWorldSpace(bind.localPos)).Magnitude<.0001,true)
p.CFrame=C.new(0,-2,0) t("small vertical motion allowed",core.resolveSupport(bind,world)~=nil,true)
p.CFrame=C.new(0,-3.1,0) t("collapse threshold disables",core.resolveSupport(bind,world),nil)
local elsewhere=r.Instance.new("Folder") p.Parent=elsewhere t("outside world invalid",core.resolveSupport(bind,world),nil)
local cs=fs.readFile("client.lua")
t("unreached bridge refused server",src:find('if not span.reached then return refuse',1,true)~=nil,true)
t("unreached bridge refused client",cs:find('not r.span.reached then return noGo',1,true)~=nil,true)
t("recall revalidates after chime",src:find('m.routeGen==routeRound and Core.resolveSupport',1,true)~=nil,true)
t("pad support update precedes occupancy",src:find('pr.A,pr.B=a,b',1,true)<src:find('local onA, onB = onPad',1,true),true)
t("round route state cleared",src:find('routeRound+=1',1,true)~=nil and src:find('pads[ch]=nil',1,true)~=nil,true)
t("recall beacon tracks same local point",cs:find('b.part.CFrame:PointToWorldSpace(b.localPos)',1,true)~=nil,true)
print("final pass",pass,"fail",fail) assert(fail==0)
