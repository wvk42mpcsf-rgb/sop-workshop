# 10 — Roadmap and open work

> **2026-11-02:** this roadmap was written at v567 and parts are out of date. Current state: section 0 of `00-START-HERE.md` and `../docs/VERSIONS.md` (v635). Release target is still **November 14, 2026**; avatars are Tab's job right now. Before release: remove the test-only item giver (`ServerScriptService.SOPTestItemGiver`, chat `/ti`).

Release target: **November 14, 2026.** Work in this order. Each item says what "done" means and what it waits on. Nothing gets published without telling the owner first; bug fixes need his yes on the exact fix.

Status as of 2026-10-30, live version **v567** (identical to v557).

## Priority 1 — Blessing avatars

Goal: all 17 at the level of Infinity, Sloth, Tank, Kangaroo and Phantom, on full **and lowest** graphics, from front, side and back.

| # | Item | Waits on | Done when |
|---|---|---|---|
| 1.1 | **Real-client check of the v553–v557 re-bakes**: Builderman, Keyboard Warrior, Phoenix (human), Judas, Berserker. Only Chronos (v552) was checked in a real client. | nothing | Screenshots front/side/back at full and lowest graphics sent to the owner, with an honest list of anything still off. |
| 1.2 | **Seraph real-client check** of the v546–v548 cleanups. | nothing | Same as above. |
| 1.3 | **Low-graphics check of the non-re-baked avatars**: Flash, Web Shooter, Seraph, Phoenix bird + egg. | nothing | Same; propose texture-only fixes for any colour bleeding. |
| 1.4 | Fix whatever 1.1–1.3 find. | the owner's yes per fix | Texture-only or small mesh fixes (`playbooks/fix-avatar-texture.md`); never rebuild. |
| 1.5 | **Judas** look changes. | the owner's reference picture (never arrived) | — |

The five favourites (Infinity, Sloth, Tank, Kangaroo, Phantom) need no avatar work. Leave them alone.

## Priority 2 — Cutscenes (Legendary and up)

| # | Item | Waits on | Done when |
|---|---|---|---|
| 2.1 | **Chronos Part 2.** | the owner's plot | Built in game like Part 1, approved by him. Do not invent the plot. |
| 2.2 | New cutscenes for Judas, Phoenix, Berserker, Necromancer, Seraph (older versions are in game). | a reference clip or plot from the owner for each | Each approved by him, built in game, no skip, at the level of Chronos Part 1 / KW v7 / Infinity. |
| 2.3 | Keyboard Warrior v7 and Infinity are approved; Chronos Part 1 is approved. | — | Leave them. |

Always show 4–6 test frames before building a full cutscene.

## Priority 3 — Bug sweep, every blessing

For each of the 17: use the ability in a real client on PC and phone, against bots and (where needed) a second player; near pillar edges; onto a collapsing pillar; with an item in hand; during Chronos's freeze; with the water high; check the client output for errors. Report real, reproducible bugs with steps (`playbooks/bug-report.md`); fix after his yes.

| # | Item | Waits on |
|---|---|---|
| 3.1 | **Hot Potato**: the throw, pass and blast have never been seen in a real game. | a **second player** within 15 studs (second test account or the owner) |
| 3.2 | **Builderman** and **Keyboard Warrior** abilities. | the owner, who is deciding what they should become. Do not change them before he says. |
| 3.3 | **Word check**: Infinity's catalog text says "Power that never runs out" and Seraph's says "blessed with divine power". Players must never see "power". | the owner's yes on replacement lines |
| 3.4 | Everyone else (Kangaroo, Flash, Tank, Swimmer, Sloth, Phantom, Web Shooter, Phoenix, Judas, Berserker, Infinity, Necromancer, Seraph, Chronos). | nothing |

Known non-bugs are listed in `09-DESIGN-PHILOSOPHY.md`; never report them.

## Priority 4 — Whole-game bug sweep

Rounds (start, fight, end, draw), items (all of them, PC + phone controls), water rise, pillar collapse, lobby, rolling (incl. pity and luck display), Index and milestones, Battle Pass display, daily rewards, settings, loading screen, kill feed, win screen, spectating. Also scan every player-facing string for "power" and "kit". Locked systems: report only.

## Priority 5 — GUI improvements

Polish panels in the Shop's style using the shared `SopUI` kit. **The Shop GUI stays exactly the same.** Pitch each change with a mock-up picture first.

## Not on the roadmap (do not start without the owner)

- New blessings. (If he asks: `playbooks/add-a-blessing.md`. A full add needs the locked roll screen, which needs his yes.)
- New items, modes, events, or anything in the rejected list (`09-DESIGN-PHILOSOPHY.md`).
- Anything that touches launch: visibility, game passes, prices, the public experience.

## Dependencies at a glance

```
owner's reference picture ──► Judas look
owner's plot ───────────────► Chronos Part 2
owner's reference/plot each ► Judas / Phoenix / Berserker / Necromancer / Seraph cutscenes
owner's decision ───────────► Builderman + Keyboard Warrior abilities
second player ──────────────► Hot Potato real test
owner's yes per fix ────────► every bug fix and every avatar fix
real-client checks (1.1–1.3) ► avatar fixes (1.4) ► every-blessing sweep (3) ► whole game (4) ► GUI (5)
```
