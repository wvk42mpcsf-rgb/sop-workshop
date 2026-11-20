# Prompt: make knockback feel punchy (Smash Bros style)

Read docs/NOV12_CHANGES.md first (sections 0.5, 4, 5). The owner loves the damage % mechanic but says knockback "is still really lacking".

How it works now:
- % lives on each fighter as attribute SOPDamagePct (ServerScriptService.SOPDamagePercentServer resets it; StarterPlayerScripts.SOPDamagePercentClient shows it).
- ServerScriptService.CombatUtil: dmgHit(model, power) adds % and returns the multiplier; dmgMult = 1 + %/100; dmgGain(power) = round(4 + power*0.14) clamped 3-20. Knock-fix switch ReplicatedStorage.KnockFixNov10c.
- All pushes go through ServerScriptService.ItemHandler push/pushItem. Final knock ≈ base × (1 + %/100) × 0.6, % cap 999. Only water kills.

Goal: hits should FEEL strong and readable, and high % should clearly mean "one more hit and you fly":
1. Hit-stop before the launch (3-7 frames; 8-12 on big hits), white flash on the target, then the launch.
2. Launch shape: a bit more upward lift on strong hits so people arc out instead of sliding; a short "tumble" spin at high %.
3. A fading trail behind a launched player (stronger at higher %), and a water-splash finish on KO.
4. Camera shake for the victim and attacker that scales with %.
5. Make low % hits push less and high % hits push MORE than now (tune the curve, not the base numbers of each item), but a 0% player standing in the middle of a pillar must not die to one normal hit. Write the old and new numbers in a table.
6. Put everything behind a new BoolValue ReplicatedStorage.KnockFeelNov12 (false = exactly as now). Don't touch odds, GUIs, blessings' abilities or prices.
Playtest with bots at 0%, 50%, 100%, 200% and tell me how far each one flies before and after.
