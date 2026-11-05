local fs=require("@lune/fs") local roblox=require("@lune/roblox")
local a=roblox.deserializePlace(fs.readFile("v721-fresh.rbxl")) local b=roblox.deserializePlace(fs.readFile("cand.rbxl"))
local db=roblox.getReflectionDatabase()
local function flat(g) local m={} for _,d in g:GetDescendants() do local t={} local c=d while c and c~=g do table.insert(t,1,c.Name) c=c.Parent end local k=table.concat(t,".") m[k]=m[k] or {} table.insert(m[k],d) end return m end
local fa,fb=flat(a),flat(b)
local plist={}
local function props(cn) if plist[cn] then return plist[cn] end local l={} local c=db:GetClass(cn) while c do for n,p in c.Properties do table.insert(l,n) end c=c.Superclass and db:GetClass(c.Superclass) end plist[cn]=l return l end
local cmpd,diffs,errs,perprop=0,{}, 0,0
local function eq(x,y) if typeof(x)~=typeof(y) then return false end if type(x)=="table" then for k,v in x do if not eq(v,y[k]) then return false end end for k in y do if x[k]==nil then return false end end return true end return x==y end
for k,la in fa do local lb=fb[k] for i,x in la do local y=lb[i]
  for _,pn in props(x.ClassName) do
    local ok1,v1=pcall(function() return x[pn] end) local ok2,v2=pcall(function() return y[pn] end)
    if ok1 and ok2 then perprop+=1
    if typeof(v1)=="Instance" and typeof(v2)=="Instance" then local function P(i) local t={} local c=i while c do table.insert(t,1,c.Name) c=c.Parent end return table.concat(t,".") end v1=P(v1) v2=P(v2) elseif typeof(v1)=="Instance" or typeof(v2)=="Instance" then v1=tostring(v1) v2=tostring(v2) end if pn~="UniqueId" and not eq(v1,v2) then table.insert(diffs,k.."."..pn) end else errs+=1 end
  end
  cmpd+=1 end end
local n={} for _,d in diffs do n[d]=1 end
print("instances compared",cmpd,"property comparisons",perprop,"differing",#diffs)
table.sort(diffs) for i,d in diffs do if i<=12 then print("  ",d) end end
-- attributes/tags
local ad=0 for k,la in fa do local lb=fb[k] for i,x in la do local y=lb[i] local ax,ay=x:GetAttributes(),y:GetAttributes() if not eq(ax,ay) then ad+=1 end local tx,ty=x:GetTags(),y:GetTags() table.sort(tx) table.sort(ty) if not eq(tx,ty) then ad+=1 end end end
print("attribute/tag differences",ad,"unreadable property pairs",errs,"UniqueId excluded (regenerated on deserialize)")
-- rigs
for _,d in a:GetDescendants() do if d.Name=="KitRigs" then local n=0 for _,c in d:GetChildren() do n+=1 end print("KitRigs children live",n) end end
for _,d in b:GetDescendants() do if d.Name=="KitRigs" then local n=0 for _,c in d:GetChildren() do n+=1 end print("KitRigs children cand",n) end end
local c1,c2,names=0,0,{}
for _,d in a:GetDescendants() do if d.Name:lower():find("kitrig") then c1+=1 table.insert(names,d.ClassName..":"..d.Name) end end
for _,d in b:GetDescendants() do if d.Name:lower():find("kitrig") then c2+=1 end end
print("instances named *KitRig*: live",c1,"cand",c2) table.sort(names) for i,v in names do if i<=40 then print("  ",v) end end
