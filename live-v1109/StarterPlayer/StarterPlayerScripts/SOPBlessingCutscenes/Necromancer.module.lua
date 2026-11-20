-- Necromancer v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: a green soul flame lights inside its ring -> wisps of light rise all around, light rings burst out, "The fallen answer to me." -> whip pan to the real Necromancer avatar in silhouette in a green mist with pillars of light -> drawn into the centre, silence -> impact frames, green-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 76728818781051, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 2.883 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Necromancer_v8.
-- v9.1 (Nov 10, part 2): own story beat "gather", T 11.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Necromancer", blessing = "Necromancer", rarity = "MYTHICAL", T = 11.0, sheet = 76728818781051,
	theme = Color3.fromRGB(70, 240, 140), deep = Color3.fromRGB(4, 28, 18), hot = Color3.fromRGB(200, 255, 220), emblem = "float",
	swarm = { sprite = "A", mode = "rise", n = 14, size = 0.12, speed = 0.8 }, burstSprite = "B", nB = 4, bSize = 0.22, backAlpha = 0.8, shakes = { 3.3 },
	line = "The fallen answer to me.", font = "rbxasset://fonts/families/Balthazar.json", noDust = true, trackAt = 2.883, story = "gather", trackFrom = 0.0 }
S.IMG = { "rbxassetid://76728818781051", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Necromancer_E = { 512, 0, 320, 320 }, Necromancer_A = { 832, 0, 192, 192 }, Necromancer_B = { 832, 192, 192, 192 }, Necromancer_C = { 512, 320, 320, 192 }, Necromancer_D = { 832, 384, 192, 128 } }
S.CUES = { { key = "track", id = 81182753996540, vol = 0.7 }, { key = "beat", id = 86077055114599, vol = 0.6 }, { key = "boom", id = 9117982785, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 },
	{ key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "wind", id = 9114374049, vol = 0.6 }, { key = "zap", id = 9114237487, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "wind", vol = 0.5 }, { at = 1.2, key = "beat", vol = 0.55 }, { at = 2.3, key = "whoosh", vol = 0.5 }, { at = 3.3, key = "zap", vol = 0.6 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 5.2, key = "wind", vol = 0.45 }, { at = 6.6, key = "zap", vol = 0.5 }, { at = 7.5, key = "rumble", vol = 0.6 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
