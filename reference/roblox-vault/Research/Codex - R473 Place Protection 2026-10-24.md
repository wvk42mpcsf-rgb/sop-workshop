---
tags: [roblox, starshard, protection, credits]
type: learning
bot: Codex
date: 2026-10-24
source: Codex inbox R473; Roblox official configuration documentation
topic: private-build place allowlist and owner credits
status: proposed; port and runtime pending
owner: Codex
created: 2026-10-24
updated: 2026-10-24
---
# R473 place protection and owner credit delivered

Default-OFF code drop: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r473-place-protection/README]]. It contains a server-only Config, pure exact PlaceId AND GameId policy, early boot gate, server-only owner-credit/watermark module, public Settings credit label and generated boot/UI integration examples. Everything is a proposal for CRD's disposable current-tree port; no live source, account, asset permission or place was changed.

Private PlaceId80233446656820 is prefilled. Actual GameId is not supplied in the current request, so the GameId allowlist is empty and **ON fails closed** until CRD records/fills the actual private universe ID. This is a public routing ID, not an account ID or secret. No guessed universe, wildcard or unconditional Studio bypass. Future public IDs are added only for the later authorized release. The default remains false, so normal local disposable development is unchanged.

The gate is before **service imports**, because imports can create Net listeners; denying only before `.start()` would leave side effects alive. On denial it returns before services, records BootOk=false/PlaceProtectionDenied=true and logs one fixed warning. The sole-entry-point assumption must be checked on the current tree; every independent gameplay Script must share the gate. The credit string is public display credit only. The watermark stays server-only. Settings uses a final scrolling row that participates in reflow/canvas calculation and cleans up signal connections; it overlays no fight controls.

Six actual-policy Luau cases are prepared; Luau/strict/Studio remain UNRUN here. Shared R472 Node verification covers boot ordering, UI integration, false new flags, duplicate rejection and preserved source behavior; 24 checks PASS overall. Additional private receipt needs allowed/denied boot with zero listener/service/reward side effects on denial, exact current hashes, actual ID pair and credits-on/off small-screen layouts.

The Roblox settings checklist is in the drop: keep **Allow users to download a copy of this Place** OFF under each place's Permissions; confirm intended ownership and least edit/publish permissions; review experience/owner-specific asset permissions and retain version history. Roblox documents copying and collaborator permissions in [Configure games and places](https://create.roblox.com/docs/projects/configure-games). No ownership transfer or settings action is performed.

Server authority remains mandatory for damage, cooldowns, validation, rewards, purchases and persistence; the allowlist adds no client trust. This drop doesn't claim a complete audit or move existing logic. A determined copier with server source can remove a check or watermark, and clients can extract art/UI/public data they receive. **No code check makes Starshard impossible to copy.** This is an honest deployment guard plus attribution, without secrets, hidden calls or destructive behavior.

Sources: [[Lead Dev's AIs/Codex Inbox]], [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/README]], [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]].
