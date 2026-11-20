# Prompt: make aiming feel good (NO aim assist)

Read docs/NOV12_CHANGES.md first. The owner says the crosshair/aiming "is still really lacking".

The aim system is in ReplicatedStorage.ItemSystem: AimCore (rules), AimController, AimCamera, AimInput, AimIndicators, AimCrosshair. StarterGui.CrosshairUI.CrosshairBuilder is the old "+" (turned OFF on purpose by the owner — leave it off). Item families: "crosshair" = straight shots (Bow-style), "arc" = thrown things (dotted arc + landing ring).

HARD RULE from the owner: NO aim assist of any kind — no snapping, no slowdown near enemies, no auto-turn, no target lock. The camera only moves from the player's own input.

Make it feel responsive and readable on phone, PC and console:
1. Crosshair: clean, small, white with a thin dark outline so it reads on any background; gets slightly bigger/brighter while charging; a quick tick/flash when a shot is released; a small red/white hit marker for 0.15 s when the SERVER confirms a hit.
2. Arc items: a smooth dotted arc + a landing ring that sits on the surface it will hit (snap to pillar tops), turns red over water so you know it'll miss.
3. Mobile: aim with the ITEM button drag at one steady rate (no acceleration, no smoothing lag); release to fire; cancel by dragging back onto the button.
4. Check every aimed item in the pool (Boomerang, Swap, Grapple Plunger, Warp Pearl, Leaf Blower, Whale Call, Rolling Log, Soap Bar, Banana Peel, Bubble Wand...) uses the right family and the shot goes where the crosshair/arc says.
5. Don't change damage, knockback, odds, GUIs or blessings. Put changes behind a new BoolValue ReplicatedStorage.AimFeelNov12 (false = exactly as now).
Playtest on PC + phone emulator in Studio, then tell me what you tested and what you couldn't.
