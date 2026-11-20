local fs=require("@lune/fs") local r=require("@lune/roblox") local l=require("@lune/luau")
local a=r.deserializePlace(fs.readFile("/tmp/v721.rbxl"))
local R="/tmp/rec/rewind/" local B="/tmp/rec/buoy/"
-- {path, baseFile or false (traversal files: base is the raw v721 source, asserted equal via dump header-stripped base), newFile}
local set={
 ["ReplicatedStorage.ItemSystem.MovementCore"]={"/tmp/rec/ext/core_base.lua",R.."core.lua"},
 ["ServerScriptService.MovementItemsServer"]={"/tmp/rec/ext/server_base.lua",R.."server.lua"},
 ["StarterPlayer.StarterPlayerScripts.MovementItemsClient"]={"/tmp/rec/ext/client_base.lua",R.."client.lua"},
 ["ReplicatedStorage.ItemSystem.ExtraDefs_Movement"]={"/tmp/rec/ext/defs_base.lua",R.."defs.lua"},
 ["ServerScriptService.CombatItemsServer"]={B.."buoy_base.lua",B.."buoy.lua"},
}
local MODE="all"
local vb=fs.readFile("/tmp/h/lb/ItemVFXBoost.lua")
local extra={
 ["ServerScriptService.ItemHandler"]={"/tmp/rec/ext/handler_base.lua","/tmp/rec/ext/handler_hl.lua"},
 ["StarterPlayer.StarterPlayerScripts.ItemVFXBoost"]={"/tmp/h/lb/vfx_base.lua","/tmp/h/lb/ItemVFXBoost_nohdr.lua"},
 ["ReplicatedStorage.ItemSystem.ItemDefs"]={"/tmp/rec/ext/slam_defs_base.lua","/tmp/rec/ext/slam_defs.lua"},
 ["ReplicatedStorage.ItemSystem.ExtraDefs_Combat"]={"/tmp/rec/ext/extra_base.lua","/tmp/rec/ext/extra.lua"},
}
if MODE=="all" then for k,v in extra do set[k]=v end end
local want=0 for _ in set do want+=1 end
local before,after,n={},{},0
for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then
 local p=d:GetFullName() if not pcall(l.compile,d.Source) then table.insert(before,p) end
 local m=set[p] if m then local b0=fs.readFile(m[1]) assert(d.Source==b0 or d.Source.."\n"==b0,"base mismatch "..p) d.Source=fs.readFile(m[2]) n+=1 print("REPLACED",p) end
 if not pcall(l.compile,d.Source) then table.insert(after,p) end
end end
table.sort(before) table.sort(after) assert(table.concat(before,"\n")==table.concat(after,"\n")) assert(n==want,"n="..n)
local b=r.deserializePlace(fs.readFile("/tmp/v721.rbxl")) local raw={} for _,d in b:GetDescendants() do if d:IsA("LuaSourceContainer") then raw[d:GetFullName()]=d.Source end end
local function sig(root) local t={} for _,d in root:GetDescendants() do t[#t+1]=d.ClassName.."|"..d:GetFullName() end table.sort(t) return t end
local sa,sb=sig(a),sig(b) assert(#sa==#sb,"instance count differs") for i=1,#sa do assert(sa[i]==sb[i],"instance differs "..sa[i]) end
print("instances identical (class+fullname):",#sa)
local ss=a:GetService("ServerStorage") local kr=ss:FindFirstChild("KitRigs") local kb=b:GetService("ServerStorage"):FindFirstChild("KitRigs")
print("KitRigs children",#kr:GetChildren(),#kb:GetChildren(),"descendants",#kr:GetDescendants(),#kb:GetDescendants())
local function props(d) local out={d.ClassName,d.Name} for _,k in {"Anchored","CanCollide","Transparency","Material","Size","Position","Color","CFrame"} do local ok,v=pcall(function() return d[k] end) if ok then out[#out+1]=k..tostring(v) end end return table.concat(out,",") end
local pa,pb={}, {} for _,d in kr:GetDescendants() do pa[#pa+1]=d:GetFullName()..props(d) end for _,d in kb:GetDescendants() do pb[#pb+1]=d:GetFullName()..props(d) end table.sort(pa) table.sort(pb)
local same=#pa==#pb for i=1,#pa do if pa[i]~=pb[i] then same=false end end
print("KitRigs props identical:",same)
local nonc,diff=0,0
for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then local p=d:GetFullName() if not set[p] then nonc+=1 if raw[p]~=d.Source then diff+=1 end end end end
local rawN=0 for _ in raw do rawN+=1 end
local cand=0 for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then cand+=1 end end
print("scripts raw",rawN,"cand",cand,"non-candidate scripts",nonc,"non-candidate source diffs",diff)
local w,c=0,0 for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then local n=d.Name local p=d:GetFullName() if n:find("Water") or n:find("Chronos") or n:find("Neo") or n:find("Blessing") or n:find("Seven") or p:find("Cutscene") then w+=1 if raw[p]~=d.Source then c+=1 end end end end
print("Water/Chronos/Neo/Seven/Blessing/Cutscene-named scripts",w,"changed",c)
assert(diff==0 and #sa==#sb and same)
print("COMBINED",MODE or "recovery+traversal",n,"replacements; compile parity",#before,#after)
