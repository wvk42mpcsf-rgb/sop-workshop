local fs=require("@lune/fs") local l=require("@lune/luau")
local src=fs.readFile("/tmp/h/lb/ItemVFXBoost.lua")
local s=src:find("SIG.Longbow = function",1,true) local e=src:find("SIG.RubberBall",s,true)-1
local code=src:sub(s,e)
local log
local V={rays=function(_,col,sz,o) table.insert(log,{"rays",n=o.n,spread=o.spread,gold=col=="gold"}) end,ring=function(_,r,col) table.insert(log,{"ring",r=r,gold=col=="gold"}) end}
local Color3={fromRGB=function() return "gold" end}
local mt={__mul=function(a) return a end,__add=function(a) return a end}
local VEC=setmetatable({},mt)
local function run(p) log={} local SIG={} local delays={}
 local f=l.load("local SIG,V,Color3,math,WHITE,UP,task,type=...\n"..code.."\nreturn SIG.Longbow")(SIG,V,Color3,math,"white",VEC,{delay=function(_,f) f() end},type)
 f(VEC,"c",VEC,nil,p) return log end
local out={}
for _,p in {20,35,50,nil} do local lg=run(p) local rings,gold=0,0 local rays for _,x in lg do if x[1]=="ring" then rings+=1 if x.gold then gold+=1 end else rays=x end end
 print(tostring(p),"rays",rays.n,"rings",rings,"goldrings",gold,"goldrays",rays.gold) end
