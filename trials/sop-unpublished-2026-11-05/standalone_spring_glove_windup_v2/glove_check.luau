local fs=require("@lune/fs") local r=require("@lune/roblox") local luau=require("@lune/luau")
local a=r.deserializePlace(fs.readFile("/tmp/f/v721-fresh.rbxl")) local changes={LabItemsR4Server="server.lua",LabItemsR4Client="client.lua"} local n=0
local err1,err2={},{}
for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then local p=d:GetFullName() if not pcall(luau.compile,d.Source) then table.insert(err1,p) end
 if changes[d.Name] then d.Source=fs.readFile(changes[d.Name]) n+=1 end
 if not pcall(luau.compile,d.Source) then table.insert(err2,p) end end end
table.sort(err1) table.sort(err2) assert(table.concat(err1,"\n")==table.concat(err2,"\n")) assert(n==2)
print("changed Source only",n,"full compile parity",#err1,#err2)
