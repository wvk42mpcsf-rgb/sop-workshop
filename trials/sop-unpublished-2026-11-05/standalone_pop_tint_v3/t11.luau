local fs=require("@lune/fs") local luau=require("@lune/luau")
local pass,fail=0,0
local function t(n,a,b) if a==b then pass+=1 else fail+=1 print("FAIL",n,a,b) end end
local src=fs.readFile("s3.lua") local base=fs.readFile("s0.lua")
local D={} D.__index=function(s,k) return s end D.__call=function(s,...) return s end
for _,m in {"__unm","__add","__sub","__mul","__div","__concat"} do D[m]=function(a,b) return setmetatable({},D) end end
D.__lt=function() return false end D.__le=function() return false end
local function dummy() return setmetatable({},D) end
local function run(line,rec)
  local expr=line:match("pcall%(push,.*%)")
  local env={push=function(...) rec.args=table.pack(...) return true end,pcall=function(f,...) return pcall(f,...) end,math={abs=function(x) return x end,max=function(...) return ... end,clamp=function(x) return x end}}
  for _,k in {"model","kr","away","hr","dir","power","lift","targetRoot","mult","knocker","tr","b","best","e","pw","def","ItemHandler","Players","Vector3","hc","kc"} do env[k]=env[k] or dummy() end
  local f=luau.load("return "..expr,{environment=env})
  f()
end
local sites={} local bsites={}
for l in src:gmatch("[^\n]+") do if l:find("pcall%(push,") and not l:find("^%s*%-%-") then table.insert(sites,l) end end
for l in base:gmatch("[^\n]+") do if l:find("pcall%(push,") and not l:find("^%s*%-%-") then table.insert(bsites,l) end end
t("7 re-entry sites in candidate",#sites,7) t("same count in baseline",#bsites,7)
for i,l in sites do local r={} run(l,r)
  t("site "..i.." 7th arg quiet=true",r.args[7],true) t("site "..i.." ignoreShield stays nil",r.args[6],nil)
  local rb={} run(bsites[i],rb) t("site "..i.." arg count baseline 5",rb.args.n,5)
  t("site "..i.." same attribution (knocker arg 5 expr)", (r.args[5]==nil)==(rb.args[5]==nil),true)
  -- textual: first five arguments identical to baseline
  t("site "..i.." args 1-5 text identical",(l:gsub(", nil, true%)",")")),bsites[i])
end
-- direct (initial) core-item call sites stay 5-arg local push => confirm
local direct=0 for l in src:gmatch("[^\n]+") do if l:find("[^%w_.]push%(.-knocker%)") and not l:find("pcall%(push") and not l:find("function") then direct+=1 end end
t("direct core sites exist",direct>20,true)
t("no other pcall(push) re-entry beyond 7",select(2,src:gsub("pcall%(push,","")),7)
-- text-level equivalence outside the designated hunks
local function strip(s) s=s:gsub(", nil, true%)",")"):gsub(", quietKnock%)",")") return s end
t("exports: quiet push + confirming pushItem",src:find("ItemHandler.push = function%(root, dir, power, lift, knocker, ignoreShield%) return push%(root, dir, power, lift, knocker, ignoreShield, true%) end")~=nil,true)
print("pass",pass,"fail",fail)
