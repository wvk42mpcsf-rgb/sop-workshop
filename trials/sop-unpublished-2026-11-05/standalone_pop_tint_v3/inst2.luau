local fs=require("@lune/fs") local luau=require("@lune/luau") local roblox=require("@lune/roblox") local serde=require("@lune/serde")
local function readall(p) return fs.readFile(p) end
local live=roblox.deserializePlace(readall("v721-fresh.rbxl"))
local function path(i) local t={} local c=i while c and c~=live do table.insert(t,1,c.Name) c=c.Parent end return table.concat(t,".") end
local function norm(s) return (s:gsub("%s+$","")) end
-- dump segments
local dump={}
for _,f in fs.readDir("base") do end
local idx=serde.decode("json",readall("index.json"))
local segByName={}
for _,e in idx do segByName[e[2]]=string.format("base/%03d.lua",e[1]) end
local scripts={}
for _,d in live:GetDescendants() do if d:IsA("LuaSourceContainer") then table.insert(scripts,d) end end
print("live LuaSourceContainers:",#scripts,"dump segments:",#idx)
local match,mismatch,missing,seen=0,0,0,{}
local live_errs=0
for _,d in scripts do
  local p=path(d) seen[p]=(seen[p] or 0)+1
  local ok=pcall(luau.compile,d.Source) if not ok then live_errs+=1 end
end
local dups=0 for p,n in seen do if n>1 then dups+=1 end end
for p,_ in segByName do if not seen[p] then missing+=1 print("dump script not in live place:",p) end end
for _,d in scripts do
  local p=path(d) local f=segByName[p]
  if f and seen[p]==1 then if norm(readall(f))==norm(d.Source) then match+=1 else mismatch+=1 print("source differs from dump:",p) end end
end
print("live source == dump:",match,"differs:",mismatch,"duplicate-path scripts:",dups,"live compile errors:",live_errs)
-- apply candidate to the 3 scripts
local repl={["StarterPlayer.StarterPlayerScripts.ItemClient"]="c_all.lua",["ReplicatedStorage.ItemSystem.AimCore"]="a1.lua",["ServerScriptService.ItemHandler"]="s3.lua",["ServerScriptService.ItemsV2Server"]="v2.lua",["ServerScriptService.LabItemsServer"]="lab.lua"}
local n=0
for _,d in scripts do local p=path(d) local f=repl[p] if f and seen[p]==1 then d.Source=norm(readall(f)).."\n" n+=1 end end
print("replaced",n,"scripts")
fs.writeFile("cand.rbxl",roblox.serializePlace(live))
-- reload both and diff instance trees
local a=roblox.deserializePlace(readall("v721-fresh.rbxl")) local b=roblox.deserializePlace(readall("cand.rbxl"))
local function flat(g) local m={} for _,d in g:GetDescendants() do local t={} local c=d while c and c~=g do table.insert(t,1,c.Name) c=c.Parent end local k=table.concat(t,".")  m[k]=(m[k] or {}) table.insert(m[k],d) end return m end
local fa,fb=flat(a),flat(b)
local na,nb=0,0 for _ in fa do na+=1 end for _ in fb do nb+=1 end
print("distinct instance paths base/cand:",na,nb)
local diffs={}
for k,la in fa do local lb=fb[k] if not lb then table.insert(diffs,"missing in cand: "..k) elseif #la~=#lb then table.insert(diffs,"count differs: "..k) else
  for i,x in la do local y=lb[i] if x.ClassName~=y.ClassName then table.insert(diffs,"class: "..k) elseif x:IsA("LuaSourceContainer") and x.Source~=y.Source then table.insert(diffs,"SOURCE: "..k) end end end end
for k in fb do if not fa[k] then table.insert(diffs,"extra in cand: "..k) end end
table.sort(diffs) print("instance-level differences:",#diffs) for _,d in diffs do print("  ",d) end
