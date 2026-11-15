# SOP v1157: checks and limits

This report describes checks, not a whole-game clearance. No game changes were made for this repository update.

## Baseline and scope

Current private v1157 was rechecked on November 15 at about 8:54 AM America/New_York. The delivered whole-place file is 37,967,560 bytes, SHA256 `f28544797ab7dcfc528dc4a73285cccc19786c64b6ef312cd3cb0084fc241fd6`. This is a fingerprint only; no binary is committed. The export has 1,717 source containers; 528 outside ServerStorage are provided. Hashes in the inventory describe sanitized reference text, not original game source.

## What passed

- All 1,717 sources compiled before the latest private release. This detects syntax errors, not gameplay errors.
- v1156 release: after reversing its intended additions and restoring the preview-lab Disabled flag, the normalized whole-place serialization matched v1155 except one generated formerly-zero UniqueId. Protected sources and avatar assets were unchanged.
- v1157 release: restoring its single server source made the normalized whole-place serialization match v1156 exactly; all UniqueIds also matched exactly. The Roblox-delivered binary was byte-exact to the candidate, published status confirmed, visibility remained PRIVATE and rollback backups were retained.
- New-item targeted engine checks covered real definitions/30 saved Tools/310 parts, reused animation/sound alias resolution, disabled preview UI and exact Index-publisher source behavior: 4/4 passed on v1156.
- Earlier new-item checks covered defense utility integration, switch refusal, round cleanup, pending-strike cancellation, a thin-wall projectile control, tether front-barrier controls, canonical Tool/grip/motion definitions and local-clone lifecycle cleanup. These were isolated fixtures with specific scopes, not an end-to-end game session.
- Latest v1157 candidate: bot Dash lane miss and bot Meteor doubled-origin behavior both failed on the unmodified v1156 source, then passed after correction. Together with handler registration and player-branch controls, 5/5 checks passed. Those checks use actual source, real engine instances/raycasts and CombatUtil, but mock the surrounding Lab framework and final N9 hit dispatch. They do not prove actual networked knockback or client movement.

## What was not tested

No full Roblox client startup, real input, touch/controller playtest, whole-round multiplayer session, network/physics feel, rendered Roblox appearance or all-30-item end-to-end acceptance was performed. Counts, syntax, code/hash identity, fragment execution and visual acceptance are separate evidence. No claim of every bug fixed or every avatar repaired is supported.

## Exact v1156 to v1157 source diff

```diff
--- published1156
+++ candidate
@@ -361,6 +361,7 @@
 	local dashLen = T.dash
 	if e then dashLen = math.clamp(flat(e.root.Position - root.Position).Magnitude - 2.2, 2, T.dash) end
 	spend(char, def, player, tool)
+	local startPos = root.Position -- capture BEFORE bot movement, matching the player lane
 	fxAll("dash", char, look, dashLen, def.id)
 	if isBot then
 		local to = root.Position + look * dashLen
@@ -369,7 +370,6 @@
 	else
 		fxTo(player, "dashMove", look, dashLen) -- the owning client flies its own body (network ownership)
 	end
-	local startPos = root.Position
 	after(0.12, function()
 		if not alive(char) or not root.Parent then return end
 		local list = Lab.inFront(char, startPos + look * (dashLen * 0.5), look, T.reach + dashLen * 0.5, 0.4, 7)
@@ -739,6 +739,7 @@
 	local _, dir = aimOf(char, root, a)
 	local look = unitFlat(dir)
 	spend(char, def, player, tool)
+	local startPos = root.Position -- every target is tested against the lane actually traveled
 	fxAll("dash", char, look, T.dist, def.id)
 	if isBot then
 		local g = groundAt(root.Position + look * T.dist, 8, char)
@@ -746,8 +747,8 @@
 	else
 		fxTo(player, "dashMove", look, T.dist)
 	end
-	for _, e in ipairs(CombatUtil.inRadius(root.Position + look * (T.dist / 2), char, T.dist / 2 + 4, CombatUtil.notProtected)) do
-		if alive(e.model) and Sh.inLane(root.Position, look, T.dist, e.root.Position, T.width) then
+	for _, e in ipairs(CombatUtil.inRadius(startPos + look * (T.dist / 2), char, T.dist / 2 + 4, CombatUtil.notProtected)) do
+		if alive(e.model) and Sh.inLane(startPos, look, T.dist, e.root.Position, T.width) then
 			hit(e, look + Vector3.new(0, 0.15, 0), T.power, T.lift, knocker, ownerId, def.id, "dash")
 		end
 	end

```
