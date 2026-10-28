# v42-combined (codex/v42-combined)

- **Branch:** `codex/v42-combined`, from master `5c8a078`. **Head:** `d4d6b3c`. Local only: not pushed, not merged into master.
- **Merges:** v40-pose-joints, v41-hero-looks-v2, v42-decoder-stage (4c79e90 = v42a), then r472-aju (f446b0b) and r473-protection (d4d6b3c = v42b).
- **check.sh:** ALL GREEN, 796 passed / 251 scenarios (`/workspace/launch/v42/check-v42-combined-b.log`); v42a was 782 / 251.
- **Builds (new files, nothing overwritten):**
  - v42b `/workspace/launch/v42/starshard-battlegrounds-v42b-combined-d4d6b3c.rbxlx`, sha256 `679f326ace23d9f8cf351f1271f4ce33d32675629596c451dec888ee5ed38226`
  - v42a `starshard-battlegrounds-v42a-combined-4c79e90.rbxlx`, sha256 `702ff98ae6488e8fe3fe533055b5c7487dd233e8a4e1acb9ff18dc1d5baf2ec0`
- **v42b flags:**
  - ON (unchanged from shipped/private): DashPrediction, StepIn, AimHelp, WallPin, M1 clips v3, NeonImpact (private test).
  - OFF: OwnerAck, MotionHandover, AirborneReconcile, InputBuffer, NetAtomic, AjuRagdoll, Protection, Credits.
  - Not on this tree: R453 Boundary, HitStopResume, ContactFeedback, DashCamera, VictimReaction.
- The snapshot has every added or modified file vs master plus the full diff.
