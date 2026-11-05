local fs=require("@lune/fs") local luau=require("@lune/luau") local roblox=require("@lune/roblox")
local V=roblox.Vector3
for _,f in {"a1.lua","c_all.lua"} do local ok,e=pcall(luau.compile,fs.readFile(f)) print(f,ok) end
-- load AimCore's pure bits: extract function + constants
local src=fs.readFile("a1.lua")
local fn=src:match("(function AimCore%.meleeReachState.-\nend\n)")
local chunk="local AimCore={MELEE_ROOT_SLACK=2.5}\n"..fn.."\nreturn AimCore"
local A=luau.load(chunk,{environment={ipairs=ipairs,math=math}})()
local pass,fail=0,0
local function t(n,g,w) if g==w then pass+=1 else fail+=1 print("FAIL",n,g,w) end end
local o=V.new(0,0,0)
local function E(x,y,z,p) return {pos=V.new(x,y,z),protected=p or false} end
t("none",A.meleeReachState(o,8,{}),nil)
t("in 8",A.meleeReachState(o,8,{E(5,0,0)}),"aligned")
t("10.5 edge",A.meleeReachState(o,8,{E(10.5,0,0)}),"aligned")
t("10.6 out",A.meleeReachState(o,8,{E(10.6,0,0)}),nil)
t("dy 7 ok",A.meleeReachState(o,8,{E(3,7,0)}),"aligned")
t("dy 7.1 out",A.meleeReachState(o,8,{E(3,7.1,0)}),nil)
t("3D dist uses dy: sqrt(100)=10 in",A.meleeReachState(o,8,{E(8,6,0)}),"aligned")
t("3D dist uses dy: sqrt(117) out",A.meleeReachState(o,8,{E(9,6,0)}),nil)
t("shielded only",A.meleeReachState(o,8,{E(4,0,0,true)}),"blocked")
t("shielded + plain",A.meleeReachState(o,8,{E(4,0,0,true),E(6,0,0)}),"aligned")
t("tide wave 16.5",A.meleeReachState(o,14,{E(16.5,0,0)}),"aligned")
t("tide wave 16.6",A.meleeReachState(o,14,{E(16.6,0,0)}),nil)
print("pass",pass,"fail",fail)
