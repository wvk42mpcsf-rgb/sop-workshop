local fs=require("@lune/fs"); local r=require("@lune/roblox"); local p=require("@lune/process")
local input,output=p.args[1],p.args[2]; assert(input and output,"usage: lune run apply_item_heartbeat_visual_pass.luau <input.rbxl> <output.rbxl>")
local g=r.deserializePlace(fs.readFile(input)); local n=g
for part in string.gmatch("StarterPlayer.StarterCharacterScripts.BackpackUI","[^%.]+") do n=n and n:FindFirstChild(part) end
assert(n and n:IsA("LocalScript") and n.Disabled~=true,"missing enabled BackpackUI")
local reps={
{'local NI_W, NI_H = 180, 34','local NI_W, NI_H = 224, 42'},
{'local NI_TEXT = 18 -- every character of the line, one size','local NI_TEXT = 20 -- larger, phone-readable heartbeat label'},
{'local NI_GOLD = Color3.fromRGB(243, 201, 131)','local NI_GOLD = Color3.fromRGB(255, 213, 92)'},
{'local NI_FULL = Color3.fromRGB(190, 206, 220)','local NI_FULL = Color3.fromRGB(148, 235, 224)'},
{'BackgroundColor3 = WHITE,\n\tBorderSizePixel = 0,\n\tVisible = false,\n\tZIndex = 40,\n\tParent = screenGui,\n})\ncorner(niPill, 10)','BackgroundColor3 = Color3.fromRGB(20, 52, 77),\n\tBorderSizePixel = 0,\n\tVisible = false,\n\tZIndex = 40,\n\tParent = screenGui,\n})\ncorner(niPill, 14)'},
{'local niGrad = mk("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(235, 241, 250)), Parent = niPill }) -- the house outline (same as a hotbar slot)','local niGrad = mk("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(35, 88, 112), Color3.fromRGB(20, 52, 77)), Parent = niPill }) -- tropical deep-water card'},
{'corner(niFlash, 10)','corner(niFlash, 14)'},
}
for i,x in ipairs(reps) do local s=n.Source; local a,b=string.find(s,x[1],1,true); assert(a and not string.find(s,x[1],b+1,true),"heartbeat anchor "..i.." not exact"); n.Source=string.sub(s,1,a-1)..x[2]..string.sub(s,b+1) end
assert(n.Source:find('local NI_W, NI_H = 224, 42',1,true)); assert(n.Source:find('Color3.fromRGB(20, 52, 77)',1,true)); assert(n.Source:find('local NI_TEXT = 20',1,true)); fs.writeFile(output,r.serializePlace(g)); print("Applied larger tropical item-heartbeat card")