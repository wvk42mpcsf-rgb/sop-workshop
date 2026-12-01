local fs=require("@lune/fs"); local r=require("@lune/roblox"); local p=require("@lune/process")
local input,output=p.args[1],p.args[2]; assert(input and output,"usage: lune run export_arena_visual_audit.luau <place.rbxl> <arena.tsv>")
local g=r.deserializePlace(fs.readFile(input)); local arena=g:FindFirstChild("Arena",true); assert(arena,"Workspace.Arena missing")
local out={"name\tparent\tpx\tpy\tpz\tsx\tsy\tsz\tr\tg\tb\ttransparency\tmaterial"}
local count=0
for _,d in arena:GetDescendants() do
 if d:IsA("BasePart") then
  local c=d.Color; local pos=d.Position; local sz=d.Size; local par=d.Parent and d.Parent:GetFullName() or ""
  table.insert(out,table.concat({d.Name,par,tostring(pos.X),tostring(pos.Y),tostring(pos.Z),tostring(sz.X),tostring(sz.Y),tostring(sz.Z),tostring(c.R),tostring(c.G),tostring(c.B),tostring(d.Transparency),tostring(d.Material)},"\t")); count+=1
 end
end
fs.writeFile(output,table.concat(out,"\n").."\n"); print("Exported "..count.." arena BaseParts")