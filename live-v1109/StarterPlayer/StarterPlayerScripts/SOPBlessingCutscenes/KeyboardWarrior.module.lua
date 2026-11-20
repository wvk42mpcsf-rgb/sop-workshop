-- KeyboardWarrior v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: one glowing keycap blinks in the dark like a cursor -> keycaps fly in from every side, cursor blocks burst out, "My words hit harder." typed in -> whip pan to the real Keyboard Warrior avatar in silhouette over rows of glowing keys -> drawn into the centre, silence -> impact frames, mint flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 3.8 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.KeyboardWarrior_v8.
-- v9.1 (Nov 10, part 2): own story beat "keys", T 9.6 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "KeyboardWarrior", blessing = "Keyboard Warrior", rarity = "LEGENDARY", T = 9.6, sheet = 131396850907662,
	theme = Color3.fromRGB(40, 235, 190), deep = Color3.fromRGB(4, 32, 30), hot = Color3.fromRGB(190, 255, 235), emblem = "type",
	swarm = { sprite = "A", mode = "fly", n = 14, size = 0.12, speed = 1.4 }, burstSprite = "B", nB = 4, bSize = 0.16, backAlpha = 0.8, shakes = { 3.3, 4.0 },
	line = "My words hit harder.", font = "rbxasset://fonts/families/RobotoMono.json", trackAt = 3.8, story = "keys", trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { KeyboardWarrior_E = { 0, 512, 320, 320 }, KeyboardWarrior_A = { 320, 512, 192, 192 }, KeyboardWarrior_B = { 320, 704, 192, 192 }, KeyboardWarrior_C = { 0, 832, 320, 192 }, KeyboardWarrior_D = { 320, 896, 192, 128 } }
S.CUES = { { key = "track", id = 84428079603692, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "beep", id = 7743999789, vol = 0.6 },
	{ key = "boom", id = 9117982785, vol = 0.6 }, { key = "click", id = 87437544236708, vol = 0.6 }, { key = "crack", id = 98479830363714, vol = 0.6 },
	{ key = "impact", id = 87571953204867, vol = 0.6 }, { key = "power", id = 9116422213, vol = 0.6 }, { key = "punch", id = 9117969687, vol = 0.6 },
	{ key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "warp", id = 9125648137, vol = 0.6 }, { key = "whip", id = 9113611449, vol = 0.6 },
	{ key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.3, key = "click", vol = 0.6 }, { at = 0.6, key = "click", vol = 0.6 }, { at = 0.9, key = "click", vol = 0.6 }, { at = 1.6, key = "beep", vol = 0.5 }, { at = 2.3, key = "whoosh", vol = 0.5 }, { at = 3.3, key = "punch", vol = 0.7 }, { at = 4.7, key = "whip", vol = 0.6 }, { at = 5.5, key = "click", vol = 0.5 }, { at = 5.8, key = "click", vol = 0.5 }, { at = 6.1, key = "click", vol = 0.5 }, { at = 6.4, key = "beep", vol = 0.45 }, { at = 8.8, key = "boom", vol = 0.55 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
