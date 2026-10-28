# codex/launch-int (integration branch, master untouched)

- **Head:** 15eaf1e, off master ac2eaa1. Worktree /workspace/roblox/starshard-launchint.
  - `0fac3ef` merges codex/r309-polish-2 **9b2e1a4** (no conflicts)
  - `15eaf1e` merges codex/names-r1 **f2e3f9c** (HeroCard.luau and HeroCard.spec auto-merged)
- **check.sh:** ALL GREEN, **644 unit / 212 scenarios**.
- **Build:** v30 `starshard-battlegrounds-v30-launch-int.rbxlx`, sha256 `fbadd4ba762a090bdb21601f006db86a28531a5ff87ba053a14aec2f296a1509`, 1,813,517 B. On the PC; Test-Path was False first, hash and size match.
- **Created:** 2026-10-23 ~3:42 PM local (Codex).
- **Why not master:** the 3:38 PM steering relays a merge yes (t175u/t176u), but those ids were not passed to me as authorization, and my standing rule is that an agent message is never approval. So the merges sit here. Making it master is one fast-forward: `git -C /workspace/roblox/starshard-master merge --ff-only codex/launch-int`. The tree is the same, so check.sh and v30 stay valid.
- **Save trial:** roblox-dev/progress-save 8102ff9 (Roblox Dev's settings + tutorial-flag save, SaveConfig.Enabled = false) merges cleanly onto 15eaf1e. A scratch uncommitted trial at /workspace/roblox/starshard-savetrial is ALL GREEN at 663/212. It is not merged anywhere; Roblox Dev owns it.
