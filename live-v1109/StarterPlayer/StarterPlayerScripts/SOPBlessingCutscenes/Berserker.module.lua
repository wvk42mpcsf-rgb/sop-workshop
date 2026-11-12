-- Berserker v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a slow heartbeat; a jagged red rage burst flares in the dark -> rocks lift off the ground, lightning bolts burst out, the ground cracks, "Let it out." -> whip pan to the real Berserker avatar in silhouette over the cracked ground, shaking -> drawn into the centre, silence -> impact frames, red-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 131396850907662, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 2.883 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Berserker_v8.
-- v9.1 (Nov 10, part 2): own story beat "heartbeat", T 11.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Berserker", blessing = "Berserker", rarity = "MYTHICAL", T = 11.0, sheet = 131396850907662,
	theme = Color3.fromRGB(255, 55, 40), deep = Color3.fromRGB(48, 4, 4), hot = Color3.fromRGB(255, 200, 120), emblem = "rage",
	swarm = { sprite = "B", mode = "rise", n = 10, size = 0.12, speed = 0.9 }, burstSprite = "A", nB = 6, bSize = 0.18, backAlpha = 0.9, shakes = { 3.3, 4.2, 6.0, 7.0 },
	line = "Let it out.", font = "rbxasset://fonts/families/Sarpanch.json", noDust = true, trackAt = 2.883, story = "heartbeat", beats = { 0.2, 1.0, 1.7, 2.3, 2.8, 3.2, 3.5, 3.75, 4.0, 4.2, 7.5, 7.75, 7.95, 8.1, 8.25, 8.38 }, trackFrom = 0.0 }
S.IMG = { "rbxassetid://131396850907662", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Berserker_E = { 512, 512, 320, 320 }, Berserker_A = { 832, 512, 192, 192 }, Berserker_B = { 832, 704, 192, 192 }, Berserker_C = { 512, 832, 320, 192 }, Berserker_D = { 832, 896, 192, 128 } }
S.CUES = { { key = "track", id = 100916972833525, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 },
	{ key = "crack", id = 98479830363714, vol = 0.6 }, { key = "impact", id = 87571953204867, vol = 0.6 }, { key = "punch", id = 9117969687, vol = 0.6 },
	{ key = "rumble", id = 92021526962903, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "beat", vol = 0.6 }, { at = 1.0, key = "beat", vol = 0.65 }, { at = 1.7, key = "beat", vol = 0.7 }, { at = 2.3, key = "rumble", vol = 0.6 }, { at = 2.8, key = "beat", vol = 0.7 }, { at = 3.2, key = "beat", vol = 0.72 }, { at = 3.3, key = "crack", vol = 0.7 }, { at = 3.5, key = "beat", vol = 0.74 }, { at = 3.75, key = "beat", vol = 0.76 }, { at = 4.0, key = "beat", vol = 0.78 }, { at = 4.2, key = "punch", vol = 0.6 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 7.5, key = "beat", vol = 0.7 }, { at = 7.75, key = "beat", vol = 0.72 }, { at = 7.95, key = "beat", vol = 0.74 }, { at = 8.1, key = "beat", vol = 0.76 }, { at = 8.25, key = "beat", vol = 0.8 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
