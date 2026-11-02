---
tags: [roblox, research, tiktok, game-ai]
source: https://www.tiktok.com/t/ZPLA9BwmY/
creator: "@crawdad115"
---
# TikTok: alpha-beta pruning on minimax (@crawdad115, ZPLA9BwmY)
Sent by Owner on 2026-10-23: "learn this and figure out what it means and apply it and test it". Filed by Ai Prompt Ideas at 11:35 AM local. Index: [[Roblox/Research/TikTok Research Index]].

## What it teaches (in plain words)
- **Minimax:** the AI looks a few moves ahead. On its own turn it picks the best result for itself (MAX). On the opponent's turn it assumes the opponent picks the worst result for the AI (MIN).
- **Alpha-beta pruning:** while searching, the AI keeps two bounds. **alpha** is the best score MAX is already guaranteed. **beta** is the best score MIN is already guaranteed. If alpha >= beta, the rest of that branch can't change the decision, so it gets skipped. The answer is **exactly the same** as minimax, with much less work.
- **The video's tree:** a MAX root with two MIN nodes, one over (6, 8) and one over (4, 9). The left MIN gives 6, so alpha = 6. On the right, the 4 makes beta = 4, and since 6 >= 4 the 9 is never looked at. The root's value is 6.

## Errors and simplifications in the video
1. **It treats alpha and beta as global variables.** That happens to work on this tiny tree but breaks on deeper ones. Each call must receive alpha and beta as **local bounds passed down the tree**, starting at -inf and +inf. Our test found a depth-3 tree where the global version is wrong: `[[[2,9],[1,4]],[[1,7],[7,7]]]` gives 9 with globals, but the true value is 7.
2. It implies the savings are automatic. They aren't. Pruning depends on **move ordering**. With random order on our trees, the effective branching factor only fell from b to about 0.7b–0.9b. With perfect ordering, the search hits the theoretical minimum.
3. It says nothing about game types. This assumes turn-based, two-player, zero-sum play where both sides see everything. A real-time battleground isn't that, so we use it as a **shallow, throttled decision helper**, not a full game solver.

## Test results (all passed)
Code: `/workspace/game-ai/alphabeta/` (Python) and `/workspace/game-ai/alphabeta/luau/` (Luau, tested under Lune 0.11.1)
- (a) The video's tree: value 6, left move chosen. Leaves visited: 6, 8, 4. **The 9 was pruned.** Passed in both Python and Luau.
- (b) Python, 2,000 random trees (depth 1–7, branching 1–5, integer leaves so ties happen): same value 2000/2000, same root move 2000/2000. With shuffled move order the value still matched and an optimal move was always chosen. Luau, 1,500 random trees: value 1500/1500, optimal move 1500/1500.
- (c) Average leaves evaluated on uniform random trees:

| b | d | minimax | AB random order | AB good order (noisy) | AB perfect order | b^(d/2) | Knuth–Moore min |
|---|---|---|---|---|---|---|---|
| 2 | 8 | 256 | 114 | 54 | 31 | 16 | 31 |
| 3 | 6 | 729 | 236 | 109 | 53 | 27 | 53 |
| 4 | 6 | 4096 | 853 | 370 | 127 | 64 | 127 |
| 5 | 5 | 3125 | 794 | 368 | 149 | 56 | 149 |
| 8 | 4 | 4096 | 1025 | 388 | 127 | 64 | 127 |
| 10 | 4 | 10000 | 2125 | 708 | 199 | 100 | 199 |
| 6 | 6 | 46656 | 5677 | 2125 | 431 | 216 | 431 |

With perfect ordering the search hits the exact Knuth–Moore minimum, b^ceil(d/2) + b^floor(d/2) - 1, which is about 2 × b^(d/2). b^(d/2) is the order of growth, not the literal count. "Noisy" means the true child value plus Gaussian noise, which stands in for a decent heuristic.

### Elite Null Sentinel 1v1 combat model (EXAMPLE VALUES, not real tuning)
- Actions: attack (8), shard blast (22, 4-round cooldown, Elite only), skill (15, 3-round cooldown, player only), dodge (2-round cooldown) and block (cuts attacks to 25% and big hits to 50%). HP is 120 for the Elite and 100 for the player.
- Each round, the Elite picks first and the player answers already knowing that pick, which is the worst case for the Elite and fits a telegraphed blast. The heuristic is the HP difference plus small cooldown terms, with ±1000 for a win or loss.
- Python, averaged over 200 random mid-fight states (same value as minimax 200/200, same move 200/200 at every depth):

| Rounds (plies) | Minimax nodes / ms | AB nodes / ms | AB + ordering nodes / ms |
|---|---|---|---|
| 2 (4) | 93 / 0.20 | 38 / 0.09 | 36 / 0.16 |
| 3 (6) | 914 / 2.02 | 159 / 0.36 | 144 / 0.68 |
| 4 (8) | 9078 / 19.3 | 590 / 1.29 | 538 / 2.41 |

  - In this small model, ordering saves few nodes and the ordering step itself costs time. Plain alpha-beta is fastest here, and ordering pays off on bigger move lists.
- Luau under Lune (iterative deepening up to that depth, 200 states, values match minimax 200/200):
  - 4 plies: about 0.05 ms per decision.
  - 6 plies: 259 nodes in 0.23 ms, against minimax's 578 leaves in 0.27 ms.
  - 8 plies: 1031 nodes in **0.88 ms**, against minimax's 5837 leaves in 2.53 ms.
  - Caps: a 300-node cap stopped at 301 nodes at depth 5 and still returned a legal move. A 2 ms time cap stopped at 2.03 ms at depth 7. A randomness setting of 0.3 picked a random move 288 times in 1000.
- What it shows about design: because the player is assumed to see the Elite's choice, the AI plays **defensively** and picks dodge a lot. That's realistic for a telegraphed blast, but in a real game you'd tune it with the difficulty knob and the heuristic.

## Applying it in Starshard
- Module: `/workspace/game-ai/alphabeta/luau/AlphaBeta.lua`, with `getMoves`, `applyMove` (returns a new state), `evaluate`, `isTerminal` and `maxDepth`. Optional: `isMaximizing`, `orderMoves`, `maxNodes`, `timeBudget` and `randomness`. It uses iterative deepening, so a cap always returns the best move from the deepest depth it finished.
- Model: `/workspace/game-ai/alphabeta/luau/SentinelCombatModel.lua`. Server example: `/workspace/game-ai/alphabeta/luau/EliteSentinelBrain.server.lua` (**not tested in Roblox Studio**). Tests: `luau/test_alphabeta.luau`.
- **When NOT to use it, or how to limit it:**
  - Battlegrounds run in real time, so keep the search shallow (2–4 rounds).
  - Decide on a throttle every 0.3–0.5 s with jitter, never every frame. Cap how many searches run per frame, and keep a 2–4 ms budget per decision.
  - Add randomness and depth as difficulty knobs so it can be beaten.
  - **Drone and Striker stay on simple rules.** Only the Elite and Sovereign Null search.
  - Run it **on the server only**. The search picks the action and existing combat code plays the telegraph and hitboxes.
  - Sovereign Null needs its own move set and model; the duel model is only a template.
