-- Phoenix v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: the phoenix flame emblem burns in out of the dark -> flames rise all around, feathers burst out on the beat, "Every ending is a spark." -> whip pan to the real Phoenix avatar in silhouette in front of its fire wings, the camera dollies up -> everything is drawn into the centre, silence -> impact frames, fire-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 4.3 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Phoenix_v8.
-- v9.1 (Nov 10, part 2): own story beat "rebirth", T 9.6 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Phoenix", blessing = "Phoenix", rarity = "LEGENDARY", T = 9.6, sheet = 131396850907662,
	theme = Color3.fromRGB(255, 120, 35), deep = Color3.fromRGB(64, 14, 6), hot = Color3.fromRGB(255, 222, 120), emblem = "pulse",
	swarm = { sprite = "A", mode = "rise", n = 14, size = 0.14, speed = 1.2 }, burstSprite = "B", nB = 5, bSize = 0.15, backAlpha = 0.8, shakes = { 3.3 },
	line = "Every ending is a spark.", font = "rbxasset://fonts/families/Fondamento.json", trackAt = 4.3, story = "rebirth", trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Phoenix_E = { 0, 0, 320, 320 }, Phoenix_A = { 320, 0, 192, 192 }, Phoenix_B = { 320, 192, 192, 192 }, Phoenix_C = { 0, 320, 320, 192 }, Phoenix_D = { 320, 384, 192, 128 } }
S.CUES = { { key = "track", id = 118249021137052, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "flap", id = 9120776015, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 },
	{ key = "launch", id = 14950556619, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 },
	{ key = "wind", id = 9114374049, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.3, key = "beat", vol = 0.5 }, { at = 1.3, key = "beat", vol = 0.55 }, { at = 2.2, key = "whoosh", vol = 0.5 }, { at = 2.45, key = "wind", vol = 0.4 }, { at = 3.3, key = "flap", vol = 0.7 }, { at = 3.3, key = "impact", vol = 0.5 }, { at = 3.45, key = "zap", vol = 0.45 }, { at = 4.7, key = "whoosh", vol = 0.6 }, { at = 8.8, key = "boom", vol = 0.55 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
