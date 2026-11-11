# Published1017: reconciliation and stale package warning

Pinned place124238640493920 version1017 pulled Nov11,2026 about00:47 America/New_York. Decompressed MD5 626396d6bf9c3ec7cfb9940f8f2ed505. Compared directly with1014:17changed/newSources,1658total. All17compile. No game writes, adoption or fixes made by this review. External comments do not establish authorship or approval.

## Do not apply stale full Sources

Glove v1013 and landing-preview v1013 package guards now fail because PillarItemsNov9Server changed Pop-Up Fort's conditional shove/gain forwarding. Do not force those guards or overwrite the newer server. No replacement rebase was made. Follow/Skip/BotAI guarded Sources still match, not whole-game compatibility proof.

##1014 findings reconciled against newer code

- Hammer: actual updated delayed callback now reselects at impact and checks attacker health. Updated extracted-function mock moves captured target100studs away; no hit attempt. This resolves the old captured-target branch in this test, not all timing/round/equipment cases in Roblox. Reach now has1.5stud slack and cone0.1slack, so do not describe it as unchanged timing/balance.
- Snowball: updated heartbeat compares target segment fraction to wall fraction and raycasts toward target body. The previous nearer-wall test now produces no hit. This resolves that branch ordering test, not every cover path. In particular rayExcl still excludes the entire Nov9Items folder containing Pop-Up Fort, so the comment claiming Fort cover works is not established by this fix. Live raycasts remain untested.
- Swap: both action and preview call new B1SwapRule with strict range, protection and water checks. Updated actual shared-rule test refuses130studtarget at120range. The old range+20 selector is no longer called by the preview. Replication, streamed geometry and caller ray exclusions still prevent an exact-destination guarantee.
- Jack box now stores anchor-relative part transforms and updates them as the supporting part moves. Spinner server and client now follow capital_geom and end on sinking/removal paths. Old no-carry trace is superseded as code state. No actual rendered moving-pillar comparison was performed. Box underwater removal reads previous b.at before updating this frame, so do not claim perfect frame synchronization.
- Earlier lower-confidence freeze/round-transition risks were not demonstrated fixed: continuous heartbeat time still uses os.clock; queued callbacks still lack a round generation token. Mirror interaction uncertainty remains a test target, not an observed incident.

## Item distribution, not blessing roll odds

Serialized ItemRehaulNov11=true, Weighted=true; weights per item Common10, Rare7, Epic4.5, Legendary2.5, Mythical1.5. Script watches received Tools in characters, Backpacks and bot packs and redraws eligible unmarked Tools from ServerStorage.Items. It does not call blessing roll remotes or write blessing odds/data. All previous Sources outside the17listed changes match1014; no blessing roll implementation change was found. This is a source comparison, not a live odds audit or proof of authority for the new item distribution.

Published item pool is still25Tools (12Batch1);40+additional completed items are not present in this snapshot. A switch scaffold is not delivery of the full overnight request.

Center orb Tool initially lives under a Workspace orb and gets marked R11Rolled on that event before pickup in the ordinary deferred sequence; owner test givers explicitly mark clones. Do not trust comments about every other gift exemption without checking its actual path and scheduling. No spending, protected-screen change or live adoption inferred.

## GUI and visual state

New GuiLayoutNov11 and LookFixNov10d flags are true in serialized snapshot. DeviceLayout, BackpackUI, damage-percent HUD, arena horizon/look and Seraph flight code changed. SOPGuiProbe records actual client GUI rectangles/text-fit for one configured user. Code comments claim client testing, but this review has no independent screenshots/device evidence, so no claim that all-device GUI or appearance is fixed. Real viewport/input/rendered verification remains needed.

Evidence: three updated extracted-source mocked checks pass for Hammer, Snowball and shared Swap range;17changed/newSourcescompile. These are code paths with doubles, not Roblox physics, multiplayer behavior, visuals, performance or fun. Earlier1014 report remains historical; use this reconciliation as current state for this pinned snapshot.
