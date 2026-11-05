local fs=require("@lune/fs") local luau=require("@lune/luau") local roblox=require("@lune/roblox")
for _,fn in {"v721-fresh.rbxl","cand.rbxl"} do
  local g=roblox.deserializePlace(fs.readFile(fn)) local n,bad,names=0,0,{}
  for _,d in g:GetDescendants() do if d:IsA("LuaSourceContainer") then n+=1 local ok=pcall(luau.compile,d.Source) if not ok then bad+=1 local c,t=d,{} while c and c~=g do table.insert(t,1,c.Name) c=c.Parent end table.insert(names,table.concat(t,".")) end end end
  table.sort(names) print(fn,"scripts",n,"compile errors",bad) fs.writeFile(fn..".errs.txt",table.concat(names,"\n"))
end
