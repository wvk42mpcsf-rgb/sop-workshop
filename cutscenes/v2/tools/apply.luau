
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local inp, outp, bdir = process.args[1], process.args[2], process.args[3]
local g=roblox.deserializePlace(fs.readFile(inp))
local SP=g:GetService("StarterPlayer"); local SPS=SP:FindFirstChild("StarterPlayerScripts")
local BC=SPS:FindFirstChild("SOPBlessingCutscenes")
local SSS=g:GetService("ServerScriptService"); local SS=g:GetService("ServerStorage")
local Old=SS:FindFirstChild("SOPCutscene_Old")
if not Old then Old=roblox.Instance.new("Folder") Old.Name="SOPCutscene_Old" Old.Parent=SS end
local stamp=process.args[4] or "v2"
local bin=roblox.Instance.new("Folder") bin.Name="SOPBlessingCutscenes_pre_"..stamp bin.Parent=Old
local moved={}
local OLDNAMES={KeyboardWarrior=true,Phoenix=true,Judas=true,Berserker=true,Necromancer=true,Seraph=true,Infinity=true,Neo=true,CS2D=true}
for _,c in BC:GetChildren() do
  local n=c.Name
  local base=string.match(n,"^(%a+)Data%d+$")
  if OLDNAMES[n] or (base and base~="Chronos") then c.Parent=bin table.insert(moved,n) end
end
-- Chronos: keep in place, keep the pre copy
local ch=BC:FindFirstChild("Chronos"); local chPre=ch:Clone() chPre.Name="Chronos_pre" chPre.Parent=bin
ch.Source=fs.readFile(bdir.."/Chronos.lua")
local inf=SPS:FindFirstChild("SOPRollCutscene")
if inf then inf.Parent=Old inf.Name="SOPRollCutscene_Infinity3D_pre_"..stamp table.insert(moved,"SOPRollCutscene(LocalScript)") end
for _,n in {"Neo","KeyboardWarrior","Phoenix","Judas","Berserker","Infinity","Necromancer","Seraph"} do
  local m=roblox.Instance.new("ModuleScript") m.Name=n m.Source=fs.readFile(bdir.."/"..n..".lua") m.Parent=BC
end
local s1=SSS:FindFirstChild("SOPBlessingCutsceneServer"); local p1=s1:Clone() p1.Name="SOPBlessingCutsceneServer_pre" p1.Parent=bin
s1.Source=fs.readFile(bdir.."/SOPBlessingCutsceneServer.lua")
local s2=SSS:FindFirstChild("SOPRollCutsceneServer"); local p2=s2:Clone() p2.Name="SOPRollCutsceneServer_pre" p2.Parent=bin
s2.Source=fs.readFile(bdir.."/SOPRollCutsceneServer.lua")
-- scripts in ServerStorage never run, but keep the parked copies inert anyway
for _,d in Old:GetDescendants() do if d:IsA("Script") or d:IsA("LocalScript") then pcall(function() d.Enabled=false end) pcall(function() d.Disabled=true end) end end
fs.writeFile(outp, roblox.serializePlace(g))
print("moved", table.concat(moved,","))
