
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process"); local luau=require("@lune/luau")
local A=roblox.deserializePlace(fs.readFile(process.args[1])) local B=roblox.deserializePlace(fs.readFile(process.args[2]))
local CH={} for k in string.gmatch(process.args[3] or "","[^,]+") do CH[k]=true end
local function scripts(root) local t={} for _,svc in root:GetChildren() do for _,d in svc:GetDescendants() do if d:IsA("LuaSourceContainer") then local k=d:GetFullName().."#"..d.ClassName t[k]=(t[k] or "").."\0"..d.Source end end end return t end
local sa,sb=scripts(A),scripts(B)
local oldSrc={} for k,v in sb do if k:find("ServerStorage.SOPCutscene_Old",1,true) then oldSrc[v]=true end end
local fail,ident,moved,changed,new=0,0,0,0,0
local LOCKW={"shop","datasave","datamanager","battlepass","battle pass","purchase","gamepass","waterdeath","waterfx","waterimmune","rollview","roundsystem","pillarcollapse","kitabilityui","sopactionhud","centerlootspawner","fontenforcer","water"}
local nlocked=0
for k,v in sa do
  if sb[k]==v then ident+=1 local low=k:lower() for _,w in LOCKW do if low:find(w,1,true) then nlocked+=1 break end end
  elseif CH[k] then changed+=1
  elseif oldSrc[v] then moved+=1
  else fail+=1 print("FAIL changed/missing: "..k) end
end
for k,v in sb do if sa[k]==nil then new+=1
  if not k:find("ServerStorage.SOPCutscene_Old",1,true) and not k:find("SOPBlessingCutscenes.",1,true) then fail+=1 print("FAIL unexpected new: "..k) end
  if not k:find("ServerStorage.",1,true) then local c,e=pcall(luau.compile,v:sub(2)) if not c then fail+=1 print("FAIL compile "..k.." "..tostring(e)) end end
end end
for k in CH do local v=sb[k] if v then local c,e=pcall(luau.compile,v:sub(2)) if not c then fail+=1 print("FAIL compile "..k.." "..tostring(e)) end end end
-- non-script census outside the cutscene parts
local function census(root) local t={} for _,svc in root:GetChildren() do local n=0 for _,d in svc:GetDescendants() do if not d:IsA("LuaSourceContainer") then n+=1 end end t[svc.ClassName]=n end return t end
local ca,cb=census(A),census(B)
for s,n in ca do if cb[s]~=n then print("census "..s.." "..n.." -> "..tostring(cb[s])) end end
local kr=B:GetService("ServerStorage"):FindFirstChild("KitRigs") print("rigs", kr and #kr:GetChildren())
print(string.format("identical %d (locked/sensitive %d) changed %d moved %d new %d FAIL %d",ident,nlocked,changed,moved,new,fail))
