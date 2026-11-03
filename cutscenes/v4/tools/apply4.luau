
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
-- apply4.luau IN OUT BUILD_DIR STAMP "Neo,Seraph" : replace the listed SOPBlessingCutscenes modules' Source in place (cutscenes v4).
local inp, outp, bdir, stamp, mods = process.args[1], process.args[2], process.args[3], process.args[4], process.args[5]
local g=roblox.deserializePlace(fs.readFile(inp))
local SPS=g:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local BC=SPS:FindFirstChild("SOPBlessingCutscenes")
local SS=g:GetService("ServerStorage")
local Old=SS:FindFirstChild("SOPCutscene_Old")
if not Old then Old=roblox.Instance.new("Folder") Old.Name="SOPCutscene_Old" Old.Parent=SS end
local bin=roblox.Instance.new("Folder") bin.Name="SOPBlessingCutscenes_pre_v4_"..stamp bin.Parent=Old
local done={}
for n in string.gmatch(mods,"[^,]+") do
  assert(n~="Chronos","Chronos is locked")
  local m=BC:FindFirstChild(n)
  assert(m and m:IsA("ModuleScript"),"missing module "..n)
  local pre=m:Clone() pre.Name=n.."_pre" pre.Parent=bin
  m.Source=fs.readFile(bdir.."/"..n..".lua")
  table.insert(done,n)
end
fs.writeFile(outp, roblox.serializePlace(g))
print("replaced", table.concat(done,","))
