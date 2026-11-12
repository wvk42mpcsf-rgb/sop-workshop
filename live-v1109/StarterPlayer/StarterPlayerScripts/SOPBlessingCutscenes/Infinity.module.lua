-- Infinity v9 (assistant, Nov 10 2026, cutscenes v9 "like Chronos": 2D custom images + the real 3D avatar). Owner Nov 9 10:57 PM: "rn it's
-- just 3d model slip and not good at all, I want ALL of them like the Chronos one, a 2d images + good models".
-- Plot: the infinity ribbon draws in, turning slowly in deep space -> glowing orbs orbit it, rings burst out, "There is no end." -> whip pan to the real Infinity avatar in silhouette in a violet nebula -> the orbs spiral into the centre, silence -> impact frames, violet-white flash into the reveal.
-- Art: one approved family-friendly sheet (rbxassetid 76728818781051, abstract shapes only: no text, faces, weapons or symbols) + the generic
-- reveal sprites. Track: the scene's approved v8 track, started at scene time 2.883 s (from 0.0 s) so its own hit lands on the
-- impact frames. Played by Cine2D. The v8 scene it replaces is kept in ServerStorage.SOPCutscene_Old.Infinity_v8.
-- v9.1 (Nov 10, part 2): own story beat "tunnel", T 11.0 s, track start re-timed so the drop still lands on the hit.
local S = { mode = "2D", key = "Infinity", blessing = "Infinity", rarity = "MYTHICAL", T = 11.0, sheet = 76728818781051,
	theme = Color3.fromRGB(150, 110, 255), deep = Color3.fromRGB(12, 6, 44), hot = Color3.fromRGB(200, 230, 255), emblem = "spin",
	swarm = { sprite = "A", mode = "orbit", n = 12, size = 0.09, speed = 1.0 }, burstSprite = "B", nB = 4, bSize = 0.22, backAlpha = 0.9, shakes = { 3.3 },
	line = "There is no end.", font = "rbxasset://fonts/families/Jura.json", trackAt = 2.883, story = "tunnel", trackFrom = 0.0 }
S.IMG = { "rbxassetid://76728818781051", "rbxassetid://83876228146362", "rbxassetid://135880945332792", "rbxassetid://72483326656233", "rbxassetid://139676754099251" } -- preloaded while the reel spins
S.R = { Infinity_E = { 0, 0, 320, 320 }, Infinity_A = { 320, 0, 192, 192 }, Infinity_B = { 320, 192, 192, 192 }, Infinity_C = { 0, 320, 320, 192 }, Infinity_D = { 320, 384, 192, 128 } }
S.CUES = { { key = "track", id = 134775930449804, vol = 0.7 }, { key = "boom", id = 9117982785, vol = 0.6 }, { key = "rumble", id = 92021526962903, vol = 0.6 },
	{ key = "zap", id = 9114237487, vol = 0.6 }, { key = "whoosh", id = 9126229490, vol = 0.6 }, { key = "warp", id = 9125648137, vol = 0.6 } }
S.sfx = { { at = 0.2, key = "rumble", vol = 0.45 }, { at = 2.3, key = "warp", vol = 0.55 }, { at = 3.3, key = "zap", vol = 0.6 }, { at = 4.9, key = "whoosh", vol = 0.6 }, { at = 6.8, key = "whoosh", vol = 0.55 }, { at = 7.5, key = "rumble", vol = 0.6 }, { at = 7.6, key = "warp", vol = 0.55 }, { at = 8.8, key = "boom", vol = 0.6 } }
function S.play2D(Cx) local Cine2D = require(script.Parent:WaitForChild("Cine2D", 5)) return Cine2D.play(Cx, S) end
return S
