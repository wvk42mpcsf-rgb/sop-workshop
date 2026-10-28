// Author: Lead Dev's Codex. Read delivered evidence; write only this review's JSON.
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const root = path.resolve(__dirname, '../../../Branches/v39h-r442-instrumentation');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const json = p => JSON.parse(read('evidence/' + p));
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const checks = [];
function check(name, ok) { checks.push({ name, pass: !!ok }); }
for (const line of read('SHA256SUMS.txt').trim().split(/\r?\n/)) {
  const m = line.match(/^([a-f0-9]{64})\s+\.\/(.+)$/);
  check('manifest syntax: ' + line.slice(0, 12), m);
  if (m) check('sha256: ' + m[2], sha(fs.readFileSync(path.join(root, m[2]))) === m[1]);
}
const blobs = [];
for (const block of read('diffs/base-e83b9f1..09430a3.diff').split('diff --git ').slice(1)) {
  const file = block.match(/^a\/(.+) b\/(.+)\r?\n/);
  const index = block.match(/^index [a-f0-9]+\.\.([a-f0-9]+)/m);
  if (!file || !index) continue;
  const bytes = fs.readFileSync(path.join(root, 'src', file[2]));
  const blob = crypto.createHash('sha1').update(Buffer.from(`blob ${bytes.length}\0`)).update(bytes).digest('hex');
  check('final git blob: ' + file[2], blob.startsWith(index[1]));
  blobs.push({ file: file[2], blob });
}
const dec = json('studio-r453-results.json');
const decoder = [], owner = [];
for (const [run, v] of Object.entries(dec.runs)) {
  const d = v.decoder;
  check(run + ' case tally', d.cases.length === 24 && d.cases.filter(c => c.status === 'pass').length === d.pass);
  decoder.push({ run, pass: d.pass, fail: d.fail, boundary: d.boundary, extra: d.extra });
  for (const [key, row] of Object.entries(v.rec)) {
    if (!['N2', 'N3', 'N5'].includes(row.case) || row.role !== 'A') continue;
    owner.push({ run, key, ok: row.ok, checksPass: row.checksPass, checksFail: row.checksFail,
      decisions: row.decisions, held: row.held, state: row.state, failed: row.failed,
      preHoldOk: row.preHoldOk, stressHeld: row.stressHeld });
  }
}
function probes(file) {
  const all = new Map();
  for (const line of read('evidence/' + file).split(/\r?\n/)) {
    const m = line.match(/^C\[([^\]]+)\] PROBE (\S+) (\d+)\/(\d+) (.*)$/);
    if (!m) continue;
    const key = m[1] + '/' + m[2];
    if (!all.has(key)) all.set(key, { total: +m[4], parts: new Map() });
    const set = all.get(key);
    check(file + ' unique chunk ' + key + '/' + m[3], !set.parts.has(+m[3]));
    set.parts.set(+m[3], m[5]);
  }
  const records = [];
  for (const [key, set] of all) {
    check(file + ' complete chunks ' + key, set.parts.size === set.total);
    const raw = Array.from({ length: set.total }, (_, i) => set.parts.get(i + 1)).join('');
    const rec = JSON.parse(raw), ev = rec.events || [];
    const restore = ev.find(e => e.tag === 'restore_after');
    const deadline = ev.filter(e => e.tag === 'deadline').at(-1);
    const pause = ev.find(e => e.tag === 'pause_before');
    const progress = restore && ev.find(e => e.tag === 'pre_animation' && e.t > restore.t && e.position - restore.position > 1e-4);
    const step = restore && progress ? { renderDelta: progress.render - restore.render,
      animationDelta: progress.animation - restore.animation, elapsedMs: (progress.t - restore.t) * 1000 } : null;
    records.push({ key, role: rec.role, clip: rec.clip, eventCount: ev.length,
      zeroReplay: ev.filter(e => e.tag === 'replay_entry' && e.speed === 0).length,
      pause, restore, deadline, firstProgress: progress, step,
      restoreCount: ev.filter(e => e.tag === 'restore_after').length,
      overflow: !!rec.overflow, rawSha256: sha(raw) });
  }
  return records;
}
const replay = { OFF: probes('studio-r457-run11-off-lnch.txt'), ON: probes('studio-r457-run12-on-lnch.txt') };
check('R457 14 local records per flag', replay.OFF.length === 14 && replay.ON.length === 14);
const contact = json('studio-r447c-results.json');
check('R447 four actual accepted hits', contact.server.length === 4 && contact.server.every(x => x.hp0 - x.hp1 === 3 && x.serverHits === 1));
const dash = json('studio-r449c-results.json');
const pose = json('studio-r451-results.json');
const manifest = read('SHA256SUMS.txt');
const report = { author: "Lead Dev's Codex", review: 'R459/R460', checks, blobs,
  sourceManifestSha256: sha(manifest), decoder, owner, replay,
  contact: { server: contact.server, clients: contact.clients.map(c => ({ client: c.client, row: c.case, fps: c.fps,
    ballCount: c.ballCount, settled: c.liveBallsAfterSettle, settings: c.settings })) },
  dash, pose: { rowCount: pose.rows.length, poseMetricsVoid: true },
  limitations: ['No Luau, strict, game-suite, Studio or generated-endpoint execution here.',
    'Integrity checks validate delivery, not gameplay acceptance. Raw place files/screenshots are not delivered.',
    'This report reproduces numerical evidence and leaves missing gates open.'] };
fs.writeFileSync(path.join(__dirname, 'source-audit.json'), JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify({ checks: checks.length, failed: checks.filter(c => !c.pass), blobs: blobs.length,
  replay: Object.fromEntries(Object.entries(replay).map(([flag, rows]) => [flag, rows.map(r => ({ key: r.key,
    speed: r.restore?.speed, zeroReplay: r.zeroReplay, step: r.step }))])) }, null, 2));
if (checks.some(c => !c.pass)) process.exitCode = 1;
