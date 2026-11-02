// Author: Lead Dev's Codex. TEMP harness correction only; never edits CRD's snapshot.
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const root = path.resolve(__dirname, '../../../Branches/v39h-r442-instrumentation');
const changes = [
  ['harness/harness-r449c/feel-trace.patch.py', [
    ['\t\tcamType = camera.CameraType.Name,', '\t\tcamType = camera.CameraType.Name,\n\t\tflag = Config.Feel.DashCamera.Enabled,\n\t\tt = os.clock(),'],
  ]],
  ['harness/harness-r449c/R449cDriver.client.luau', [
    ['if r.frame > f0 and r.frame <= f1 then', 'if r.camType == "Scriptable" then'],
    ['elseif r.frame > f1 then', 'elseif r.camType == "Custom" and r.frame > f1 then'],
    ['\ttask.wait(0.4)\n\treturn string.format(\n\t\t"fps=%d firstApplyAge=', '\tlog("D6TRACE " .. game:GetService("HttpService"):JSONEncode(tr))\n\ttask.wait(0.4)\n\treturn string.format(\n\t\t"fps=%d firstApplyAge='],
    ['local adopted, seenPhase = 0, {}', 'local seenPhase = {}'],
    ['\tfor k in seenPhase do\n\t\tif string.find(string.lower(k), "dash", 1, true) then\n\t\t\tadopted += 1\n\t\tend\n\tend\n', ''],
    ['predictedIntents=%d adoptedDashPhaseSeen=%d phase0=%s', 'predictedIntents=%d adoptionEvidence=unrun phase0=%s'],
    ['intents - i0, adopted, phase0,', 'intents - i0, phase0,'],
  ]],
];
let diff = '';
const report = [];
for (const [file, edits] of changes) {
  const originalBytes = fs.readFileSync(path.join(root, file));
  const original = originalBytes.toString('utf8').replace(/\r\n/g, '\n');
  let candidate = original;
  for (const [before, after] of edits) {
    if (candidate.split(before).length !== 2) throw Error('unique context required: ' + file + ': ' + before);
    candidate = candidate.replace(before, after);
  }
  // Emit separate small unified hunks, preserving unchanged lines as context.
  const a = original.trimEnd().split('\n'), b = candidate.trimEnd().split('\n');
  const dp = Array.from({ length: a.length + 1 }, () => new Uint16Array(b.length + 1));
  for (let i = a.length - 1; i >= 0; i--) for (let j = b.length - 1; j >= 0; j--)
    dp[i][j] = a[i] === b[j] ? dp[i + 1][j + 1] + 1 : Math.max(dp[i + 1][j], dp[i][j + 1]);
  const ops = [];
  let i = 0, j = 0;
  while (i < a.length || j < b.length) {
    if (i < a.length && j < b.length && a[i] === b[j]) { ops.push([' ', a[i], i + 1, j + 1]); i++; j++; }
    else if (i < a.length && (j === b.length || dp[i + 1][j] >= dp[i][j + 1])) { ops.push(['-', a[i], i + 1, j + 1]); i++; }
    else { ops.push(['+', b[j], i + 1, j + 1]); j++; }
  }
  const ranges = [];
  ops.forEach((op, k) => {
    if (op[0] === ' ') return;
    const lo = Math.max(0, k - 2), hi = Math.min(ops.length, k + 3), last = ranges.at(-1);
    if (last && lo <= last[1]) last[1] = Math.max(last[1], hi); else ranges.push([lo, hi]);
  });
  diff += `diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n`;
  for (const [lo, hi] of ranges) {
    const hunk = ops.slice(lo, hi);
    diff += `@@ -${hunk[0][2]},${hunk.filter(o => o[0] !== '+').length} +${hunk[0][3]},${hunk.filter(o => o[0] !== '-').length} @@\n`;
    diff += hunk.map(o => o[0] + o[1] + '\n').join('');
  }
  const reconstructed = ops.filter(o => o[0] !== '-').map(o => o[1]).join('\n') + '\n';
  if (reconstructed !== candidate) throw Error('reconstruction mismatch: ' + file);
  report.push({ file, sourceSha256: crypto.createHash('sha256').update(originalBytes).digest('hex'), uniqueEdits: edits.length,
    reconstruction: 'PASS', sourceUntouched: true });
}
fs.writeFileSync(path.join(__dirname, 'r449c-measurement-only.diff'), diff);
fs.writeFileSync(path.join(__dirname, 'measurement-fix-check.json'), JSON.stringify({ author: "Lead Dev's Codex", report,
  productEdits: 0, savedFlagChanges: 0, luau: 'not_run', studio: 'not_run',
  note: 'Apply to TEMP harness only; regenerate its Feel trace build from pristine reviewed source. Ordinary-input adoption remains UNRUN.' }, null, 2) + '\n');
console.log(JSON.stringify(report));
