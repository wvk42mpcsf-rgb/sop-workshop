
-- apply_update.luau <in> <out> <builddir> : the place already has cutscenes v2 (p1); replace the v2 sources in place
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local g=roblox.deserializePlace(fs.readFile(process.args[1])) local bdir=process.args[3]
local BC=g:GetService("StarterPlayer").StarterPlayerScripts.SOPBlessingCutscenes
local SSS=g:GetService("ServerScriptService")
assert(g:GetService("ServerStorage"):FindFirstChild("SOPCutscene_Old"), "no SOPCutscene_Old: use apply.luau")
for _,n in {"Neo","KeyboardWarrior","Phoenix","Judas","Berserker","Infinity","Necromancer","Seraph","Chronos"} do
  local m=BC:FindFirstChild(n) assert(m and m:IsA("ModuleScript"), n)
  if n~="Chronos" then assert(string.find(m.Source,"cutscenes v2",1,true) or n=="Neo", "not a v2 module: "..n) end
  m.Source=fs.readFile(bdir.."/"..n..".lua")
end
SSS.SOPBlessingCutsceneServer.Source=fs.readFile(bdir.."/SOPBlessingCutsceneServer.lua")
SSS.SOPRollCutsceneServer.Source=fs.readFile(bdir.."/SOPRollCutsceneServer.lua")
fs.writeFile(process.args[2], roblox.serializePlace(g))
print("updated in place")
