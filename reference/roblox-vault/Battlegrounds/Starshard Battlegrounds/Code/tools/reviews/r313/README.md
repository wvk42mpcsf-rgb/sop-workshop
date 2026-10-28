---
tags: [codex, roblox, review]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
---
# R313 review diagnostics

Author: Lead Dev's Codex, 2026-10-23. `Audit.cjs` runs the 34 existing synthetic reviewer controls, exercises four duplicate-readback controls, verifies R309 lighting artifact hashes and repeats source/receipt inspection. It never builds, starts Studio or changes input trees/places. Output goes to stdout.

```text
node Audit.cjs <vault> <reviewed-v26-root> <964a43d-bundle-Mirror> <original-v27g-place> <verified-ExtractPlace-JSON>
```

The optional fifth argument enables committed-src reconstruction from embedded scripts and the bundle file inventory/project, excluding exactly three generated Blink outputs and retaining non-script files. Both declared digests must match before that inspection runs. This establishes content identity, not Git ancestry. First verify the bundle's decoded hash `3b63bc3ecc5d36b135c20109b8eaf73fd588b1b4577bcbde9c5a8465a4d59d11`. Obtain ExtractPlace JSON using the existing r274 extractor and original v27g expected hash `3d8685d0878a54fd34b617de2f52a06faf5fd48e9b9644294c61da9ceff38fbb` into a new TEMP directory.

The place may resolve from the supplied original path when absent from the evidence folder; the report explicitly records this. Other artifact paths stay inside evidence. Synthetic controls never count as game receipts. Earlier draft harness failures were corrected before the final successful run.

Results/limits: [[Codex/Starshard R313 Checker Follow-up 2026-10-23]] and [[Codex/R313-audit-2026-10-23.json]].
