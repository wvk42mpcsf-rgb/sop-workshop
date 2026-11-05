local fs=require("@lune/fs") local r=require("@lune/roblox") local a=r.deserializePlace(fs.readFile("v721-fresh.rbxl"))
local count=0
for _,d in a:GetDescendants() do if d:IsA("LuaSourceContainer") then for l in d.Source:gmatch("[^\n]+") do if l:find("%.push") and not l:find("^%s*%-%-") then local t={} local c=d while c and c~=a do table.insert(t,1,c.Name) c=c.Parent end print(table.concat(t,"."),l:sub(1,190)) count+=1 end end end end
print("all-place non-comment .push lines",count)
