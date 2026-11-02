// Author: Lead Dev's Codex. Read-only delivered-source review; no Luau or Studio execution.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const code = path.resolve(__dirname, '../../..');
const branch = path.join(code, 'Branches/v39d-m1v3-neon');
const read = p => fs.readFileSync(path.join(branch, p), 'utf8').replace(/\r\n/g, '\n');
const hash = (algorithm, content) => crypto.createHash(algorithm).update(content).digest('hex');
const blob = content => hash('sha1', Buffer.concat([Buffer.from(`blob ${Buffer.byteLength(content)}\0`), Buffer.from(content)]));
const diff = read('v39d-m1v3-neon.diff');
const checks = [], files = [];
function check(name, fn) { fn(); checks.push(name); }
for (const section of diff.split('diff --git ').slice(1)) {
  const name = section.match(/^a\/(.+) b\/\1\n/)[1];
  const expected = section.match(/^index [0-9a-f]+\.\.([0-9a-f]+)/m)[1];
  const source = read(name), lines = source.split('\n');
  check(`${name}: postimage blob`, () => assert(blob(source).startsWith(expected)));
  const hunks = section.split(/(?=^@@ )/m).slice(1);
  for (const hunk of hunks) {
    const header = hunk.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@[^\n]*\n/);
    const rows = hunk.slice(header[0].length).split('\n').filter(x => x.startsWith(' ') || x.startsWith('+')).map(x => x.slice(1));
    check(`${name}: hunk at ${header[1]}`, () => {
      assert.equal(rows.length, header[2] === undefined ? 1 : Number(header[2]));
      assert.deepEqual(lines.slice(Number(header[1]) - 1, Number(header[1]) - 1 + rows.length), rows);
    });
  }
  files.push({ path: name, sha256: hash('sha256', source), gitBlob: blob(source), hunks: hunks.length });
}
const fx = read('src/client/Controllers/CombatFx.luau');
const input = read('src/client/Controllers/Input.luau');
const ack = read('src/shared/Logic/OwnerAck.luau');
const anim = read('src/client/Vfx/M1Anim.luau');
const server = read('src/server/Services/CombatService.luau');
check('one shared presenter', () => assert.equal((fx.match(/local function presentMove\(/g) || []).length, 1));
check('M1 hooks retained', () => assert(fx.includes('M1Anim.start()') && fx.includes('M1Anim.stop(model)')));
check('owner observer stream ignored when enabled', () => assert(/Config.OwnerAck.Enabled and data.Fighter == player.Character/.test(fx)));
check('buffer correlation at actual dispatch', () => assert(input.indexOf('CombatFx.beginOwnerRequest()') > input.indexOf('local function sendSlot(')));
check('flag remains off', () => assert(/OwnerAck\s*=\s*{\s*Enabled\s*=\s*false/.test(read('src/shared/Config.luau'))));
check('accepted matching pending settles', () => assert(ack.includes('(kind == "present" or kind == "reconcile") and matches') && ack.includes('fadePending = false, settle = true, present = true')));
check('server limiter before owner identity branch', () => assert(server.indexOf('local fighter = intentFighter(player)', server.indexOf('Net.UseMove.On')) < server.indexOf('data.Rig ~= fighter.model')));
check('readiness guard retained', () => assert(anim.includes('loaded.Length > 0')));
const drop = path.join(code, 'drops/2026-10-24-r434-loader-ownership');
// Token comparison preserves quoted/backtick strings; skips whitespace/comments only.
function tokens(source) {
  const list = source.match(/--\[\[[\s\S]*?\]\]|--[^\n]*|\[\[[\s\S]*?\]\]|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`|[A-Za-z_][A-Za-z_0-9]*|\d+(?:\.\d+)?|\S/g).filter(t => !t.startsWith('--'));
  return list.filter((t, i) => !(t === ',' && list[i + 1] === '}'));
}
for (const file of ['tests/M1AnimOwnership.spec.luau', 'tests/runtime/owner-ack-harness.scenario.luau', 'tests/runtime/harness/OwnerAckHarness.luau', 'tests/runtime/run-owner-ack.luau']) {
  check(`${file}: drop token identity`, () => assert.deepEqual(tokens(read(file)), tokens(fs.readFileSync(path.join(drop, file), 'utf8'))));
}
const proposal = fs.readFileSync(path.join(drop, 'proposal/src/client/Vfx/M1Anim.luau'), 'utf8');
const oldOwnership = 'local owner = playingAnimator[model]\n\treturn owner ~= nil and owner:IsDescendantOf(model) and animatorOf(model) == owner';
const newOwnership = 'local owner: Animator? = playingAnimator[model]\n\tlocal selected = animatorOf(model)\n\treturn owner ~= nil and selected ~= nil and owner:IsDescendantOf(model) and rawequal(selected, owner)';
check('loader equals proposal plus declared strict correction', () => {
  assert(proposal.includes(oldOwnership));
  assert.deepEqual(tokens(anim), tokens(proposal.replace(oldOwnership, newOwnership)));
});
check('no track ancestry ownership', () => assert(!anim.includes('current:IsDescendantOf(model)')));
const result = { scope: 'Delivered LF-normalized postimage blob/hunk identity and static contracts only',
  declaredHead: '3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c', commitObjectVerified: false,
  checks: checks.length, passed: true, files, diffSha256: hash('sha256', diff),
  diagnostics: { unsafeTrackAncestryPresent: anim.includes('not current:IsDescendantOf(model)'),
    coldPlayCanLoad: /function M1Anim.play[\s\S]*?track\(animator/.test(anim), generatedEndpointsDelivered: false },
  luauExecuted: false, studioExecuted: false, crdReportedDefaultTests: { unit: 753, runtime: 239 },
  flagOnAcceptance: 'CRD reports 239/239 simulated suite; N1-N5 NOT RUN; feature remains OFF' };
fs.writeFileSync(path.join(__dirname, 'source-audit.json'), JSON.stringify(result, null, 2) + '\n');
console.log(JSON.stringify({ checks: result.checks, files: files.length, passed: true, diagnostics: result.diagnostics }));
