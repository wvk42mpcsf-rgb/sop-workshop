// Author: Lead Dev's Codex. Independent unified-diff application and source-contract checks; no Luau execution.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8').replace(/\r\n/g, '\n');
const hash = (a, s) => crypto.createHash(a).update(s).digest('hex');
const blob = s => hash('sha1', Buffer.concat([Buffer.from(`blob ${Buffer.byteLength(s)}\0`), Buffer.from(s)]));
const checks = [];
function check(name, f) { f(); checks.push(name); }
function apply(original, section) {
  const m = section.match(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@\n/m);
  assert(m, 'one supported full-file hunk required');
  const old = original === '' ? [] : original.slice(0, -1).split('\n');
  const out = [], before = [];
  for (const row of section.slice(section.indexOf(m[0]) + m[0].length).trimEnd().split('\n')) {
    assert(['+', '-', ' '].includes(row[0]), 'invalid row prefix');
    if (row[0] !== '+') before.push(row.slice(1));
    if (row[0] !== '-') out.push(row.slice(1));
  }
  assert.equal(Number(m[1]), old.length ? 1 : 0);
  assert.equal(Number(m[3]), 1);
  assert.equal(before.length, Number(m[2]));
  assert.equal(out.length, Number(m[4]));
  assert.deepEqual(before, old, 'exact preimage required');
  return out.join('\n') + '\n';
}
const receipt = JSON.parse(read('provenance.json'));
const file = receipt.source.path;
const before = read('reference/' + file), after = read('proposal/' + file), diff = read('loader-ownership.diff');
check('frozen dae264d loader SHA-256', () => assert.equal(hash('sha256', before), '625ca5f8d2c54b95557f2940d01199e1b7776abbc7b4fdd899933c86d09ef4fe'));
check('reference Git blob', () => assert.equal(blob(before), receipt.source.beforeBlob));
check('proposal Git blob', () => assert.equal(blob(after), receipt.source.afterBlob));
check('proposal SHA-256', () => assert.equal(hash('sha256', after), receipt.source.afterSha256));
check('diff SHA-256', () => assert.equal(hash('sha256', diff), receipt.diffSha256));
check('independent loader patch application', () => assert.equal(apply(before, diff), after));
check('altered preimage rejected', () => assert.throws(() => apply(before.replace('local M1Anim = {}', 'local M1Anim = { changed = true }'), diff)));
check('malformed hunk rejected', () => assert.throws(() => apply(before, diff.replace(/@@ -1,\d+/, '@@ -1,1'))));
check('track ancestry removed', () => assert(!after.includes('current:IsDescendantOf(model)')));
check('ownership captured only after successful Play', () => assert(after.indexOf('playingAnimator[model] = animator') > after.indexOf('if not ok then', after.indexOf('loaded:Play('))));
check('Animator identity and ancestry both required', () => assert(after.includes('owner:IsDescendantOf(model) and animatorOf(model) == owner')));
check('stop clears both maps before protected Stop', () => {
  const body = after.split('function M1Anim.stop(model: Model)')[1].split('function M1Anim.play(')[0];
  assert(body.indexOf('playing[model] = nil') < body.indexOf('pcall('));
  assert(body.indexOf('playingAnimator[model] = nil') < body.indexOf('pcall('));
});
check('completion and immediate stale ownership checks', () => {
  const body = after.split('function M1Anim.isPlaying(')[1];
  assert(body.includes('not ownsPlaying(model)') && body.includes('playingAnimator[model] = nil'));
});
check('published/review clip construction and warmup unchanged', () => {
  assert.equal(after.split('-- R430: a clip never starts')[0].split('local playingAnimator:')[1].split('\n').slice(1).join('\n'), before.split('-- R430: a clip never starts')[0].split('local playing:')[1].split('\n').slice(1).join('\n'));
  const warm = s => s.slice(s.indexOf('local function allNames()'), s.indexOf('-- v39d: fetch'));
  // The start loop follows the warm-up functions; compare only the shared unchanged prime/watch prefix.
  const prime = s => s.slice(s.indexOf('local function allNames()'), s.indexOf('function M1Anim.start()'));
  assert.equal(prime(after), prime(before));
});
check('exactly one Play, readiness and review gate preserved', () => {
  assert.equal((after.match(/:Play\(/g) || []).length, 1);
  assert(after.includes('loaded.Length > 0') && after.includes('M1AnimLogic.reviewOn(isStudio'));
});
const tests = read('test-harness.diff');
check('test diff SHA-256', () => assert.equal(hash('sha256', tests), receipt.testDiffSha256));
for (const section of tests.split('diff --git ').slice(1)) {
  const p = section.match(/^a\/(.+) b\/\1\n/)[1];
  const target = read(p);
  check(`${p}: independent new-file application`, () => assert.equal(apply('', section), target));
  check(`${p}: postimage blob`, () => assert(section.includes('..' + blob(target))));
}
const spec = read('tests/M1AnimOwnership.spec.luau');
check('six actual-loader behavioral controls prepared', () => {
  assert.equal((spec.match(/cases\["R434/g) || []).length, 6);
  assert(spec.includes('luau.compile(fs.readFile("src/client/Vfx/M1Anim.luau"))'));
  assert(spec.includes('Parent = nil') && spec.includes('for _ = 1, 8'));
});
const harness = read('tests/runtime/harness/OwnerAckHarness.luau');
check('flag enabled through pre-load Config patch hook', () => assert(harness.includes('["src/shared/Config.luau"] = function(config)') && harness.includes('config.OwnerAck.Enabled = true')));
check('explicit and partial identities not repaired', () => assert(harness.includes('data.RequestId == nil and data.Rig == nil') && harness.includes('world.rawClient = raw')));
check('payload copy and per-client nonwrapping IDs', () => assert(harness.includes('table.clone(data)') && harness.includes('payload.Rig = player.Character') && harness.includes('id <= 4294967295')));
const scenarios = read('tests/runtime/owner-ack-harness.scenario.luau');
check('four independent server/adapter controls prepared', () => assert.equal((scenarios.match(/cases\["R434/g) || []).length, 4));
check('nested control worlds check server-thread errors', () => assert.equal((scenarios.match(/clean\(world\)/g) || []).length, 5));
const runner = read('tests/runtime/run-owner-ack.luau');
check('separate full-suite runner checks errors and empty matches', () => assert(runner.includes('#world.errors > 0') && runner.includes('passed > 0') && runner.includes('%.scenario%.luau$')));
check('default flag is unchanged and off in delivered integration', () => assert(/OwnerAck\s*=\s*{\s*Enabled\s*=\s*false/.test(fs.readFileSync(path.resolve(root, '../../Branches/v39d-m1v3-neon/src/shared/Config.luau'), 'utf8'))));
const inventory = [file, ...receipt.testPaths].map(p => ({ path: p, sha256: hash('sha256', p === file ? after : read(p)) }));
fs.writeFileSync(path.join(root, 'verification-result.json'), JSON.stringify({ passed: true, checks: checks.length,
  scope: 'integrity/application/static only', checksPassed: checks, inventory, unitCasesPrepared: 6,
  runtimeCasesPrepared: 4, luauExecuted: false, studioExecuted: false }, null, 2) + '\n');
console.log(JSON.stringify({ passed: true, checks: checks.length, luauExecuted: false, studioExecuted: false }));
