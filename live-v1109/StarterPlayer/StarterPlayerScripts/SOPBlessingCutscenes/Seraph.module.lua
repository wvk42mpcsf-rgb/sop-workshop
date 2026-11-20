-- Seraph v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a halo lights above two wings of light in a deep blue sky -> feathers fall, halo rings burst out, clouds glow below, "Look up." -> whip pan to the real Seraph avatar in silhouette in the light -> drawn into the centre, silence -> impact frames, white-gold flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 76728818781051, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 1.01 s (from 0.01 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Seraph_v8.
-- v9.1 (Nov 10, part 2): own story beat "eye", T 12.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Seraph", blessing = "Seraph", rarity = "CELESTIAL", T = 12.0, sheet = 76728818781051,
	theme = Color3.fromRGB(255, 226, 150), deep = Color3.fromRGB(30, 40, 80), hot = Color3.fromRGB(255, 250, 225), emblem = "float",
	swarm = { sprite = "A", mode = "fall", n = 14, size = 0.11, speed = 0.8 }, burstSprite = "B", nB = 4, bSize = 0.24, backAlpha = 0.9, shakes = { 3.3 },
	line = "Look up.", font = "rbxasset://fonts/families/AccanthisADFStd.json", trackAt = 1.01, story = "eye", trackFrom = 0.01 }
S.IMG = { "rbxassetid://76728818781051", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Seraph_E = { 0, 512, 320, 320 }, Seraph_A = { 320, 512, 192, 192 }, Seraph_B = { 320, 704, 192, 192 }, Seraph_C = { 0, 832, 320, 192 }, Seraph_D = { 320, 896, 192, 128 } }
S.CUES = { { key = "track", id = 80235001403795, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "flap", id = 9120776015, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 },
	{ key = "launch", id = 14950556619, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whip", id = 9113611449, vol = 0.6 },
	{ key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "wind", id = 9114374049, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "wind", vol = 0.45 }, { at = 2.3, key = "flap", vol = 0.6 }, { at = 3.3, key = "launch", vol = 0.55 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 7.2, key = "zap", vol = 0.5 }, { at = 7.5, key = "rumble", vol = 0.55 }, { at = 7.9, key = "launch", vol = 0.55 }, { at = 8.2, key = "whoosh", vol = 0.6 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
