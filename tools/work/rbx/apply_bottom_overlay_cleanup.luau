local fs=require("@lune/fs"); local r=require("@lune/roblox"); local p=require("@lune/process")
local input,output=p.args[1],p.args[2]; assert(input and output,"usage: lune run apply_bottom_overlay_cleanup.luau <input.rbxl> <output.rbxl>")
local g=r.deserializePlace(fs.readFile(input)); local n=g
for part in string.gmatch("StarterPlayer.StarterCharacterScripts.BackpackUI","[^%.]+") do n=n and n:FindFirstChild(part) end
assert(n and n:IsA("LocalScript") and n.Disabled~=true,"missing enabled BackpackUI")
local s=n.Source
local p0=string.find(s,'Name = "BottomFade"',1,true); assert(p0,"BottomFade anchor missing")
local p1=string.find(s,'Size = UDim2.new(1, 0, 0, 150)',p0,true); assert(p1 and p1-p0<500,"BottomFade size anchor not scoped")
local p2=string.find(s,'BackgroundColor3 = BLACK',p0,true); assert(p2 and p2-p0<500,"BottomFade color anchor not scoped")
local a,b=string.find(s,'Size = UDim2.new(1, 0, 0, 150)',p0,true); s=string.sub(s,1,a-1)..'Size = UDim2.new(1, 0, 0, 112)'..string.sub(s,b+1)
a,b=string.find(s,'BackgroundColor3 = BLACK',p0,true); assert(a and a-p0<500,"BottomFade color changed unexpectedly"); s=string.sub(s,1,a-1)..'BackgroundColor3 = Color3.fromRGB(18, 61, 78)'..string.sub(s,b+1)
local g0=string.find(s,'NumberSequenceKeypoint.new(1, 0.45)',p0,true); assert(g0 and g0-p0<900,"BottomFade gradient anchor missing")
a,b=string.find(s,'NumberSequenceKeypoint.new(1, 0.45)',p0,true); s=string.sub(s,1,a-1)..'NumberSequenceKeypoint.new(1, 0.72)'..string.sub(s,b+1)
n.Source=s
assert(n.Source:find('Size = UDim2.new(1, 0, 0, 112)',1,true)); assert(n.Source:find('BackgroundColor3 = Color3.fromRGB(18, 61, 78)',1,true)); assert(n.Source:find('NumberSequenceKeypoint.new(1, 0.72)',1,true)); fs.writeFile(output,r.serializePlace(g)); print("Removed heavy black bottom HUD overlay")