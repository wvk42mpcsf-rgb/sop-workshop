-- Judas v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a gold coin spins on its edge in a violet night -> gold coins rain, the coin stops face-on and violet smoke bursts out, "Keep your friends close." -> whip pan to the real Judas avatar in silhouette over a pile of gold -> drawn into the centre, silence -> impact frames, gold-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 4.6 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Judas_v8.
-- v9.1 (Nov 10, part 2): own story beat "teleport", T 9.6 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Judas", blessing = "Judas", rarity = "LEGENDARY", T = 9.6, sheet = 131396850907662,
	theme = Color3.fromRGB(255, 196, 55), deep = Color3.fromRGB(44, 16, 66), hot = Color3.fromRGB(255, 240, 170), emblem = "flip",
	swarm = { sprite = "A", mode = "fall", n = 14, size = 0.13, speed = 1.3 }, burstSprite = "B", nB = 6, bSize = 0.2, backAlpha = 0.85, shakes = { 3.3 },
	line = "Keep your friends close.", font = "rbxasset://fonts/families/GrenzeGotisch.json", trackAt = 4.6, story = "teleport", trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Judas_E = { 512, 0, 320, 320 }, Judas_A = { 832, 0, 192, 192 }, Judas_B = { 832, 192, 192, 192 }, Judas_C = { 512, 320, 320, 192 }, Judas_D = { 832, 384, 192, 128 } }
S.CUES = { { key = "track", id = 111590175133248, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "beep", id = 7743999789, vol = 0.6 },
	{ key = "boom", id = 9117982785, vol = 0.6 }, { key = "click", id = 87437544236708, vol = 0.6 }, { key = "crack", id = 98479830363714, vol = 0.6 },
	{ key = "impact", id = 87571953204867, vol = 0.6 }, { key = "pop", id = 9113263647, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 },
	{ key = "warp", id = 9125648137, vol = 0.6 }, { key = "whip", id = 9113611449, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.3, key = "beat", vol = 0.5 }, { at = 1.2, key = "click", vol = 0.6 }, { at = 2.3, key = "whoosh", vol = 0.5 }, { at = 3.3, key = "pop", vol = 0.7 }, { at = 4.7, key = "warp", vol = 0.6 }, { at = 5.83, key = "warp", vol = 0.6 }, { at = 5.9, key = "whoosh", vol = 0.5 }, { at = 6.78, key = "warp", vol = 0.65 }, { at = 6.85, key = "whip", vol = 0.5 }, { at = 8.8, key = "boom", vol = 0.55 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
