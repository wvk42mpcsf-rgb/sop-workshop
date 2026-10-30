# Release handoff checklist

This is a quick handoff for the Nov 14, 2026 target, not a release approval. The detailed procedure remains in `01-SAFETY.md` and `08-TOOLS.md`.

## Before any publish
- Have one editor publishing at a time, and tell Nguyen before publishing.
- Start from the exact current live place; never use a fresh place or the `FOLK/scripts/` read-only export as the publish source. Recheck the live version immediately before publishing.
- Keep a rollback. Validate the full place, expected services and scripts, and hashes of protected scripts. Review the changed-script list and scan for secrets.
- After a publish, download/compare the resulting place, confirm it remains private, then test on a real client. Do not describe a test as complete without evidence.
- Never write player data or publish while someone is testing. v557 is the pre-Folk backup; v558-561 were bad test pushes; v564 is the current version recorded in the handoff.

## Open verification work
- Kangaroo middle-pillar jump and Hot Potato throw tests.
- Bug sweep and GUI polish, excluding Shop GUI.
- Replace Builderman and Keyboard Warrior placeholder icons.
- Check later texture re-bakes at low graphics on a real client; still unverified.
- Chronos Part 2 is waiting for Nguyen's plot.

## Protected areas
Do not touch Shop, data saving, Battle Pass, purchases, round system, pillar collapse, water, roll cutscene, gamepasses, or player data without Nguyen's explicit approval.

-- Folk
