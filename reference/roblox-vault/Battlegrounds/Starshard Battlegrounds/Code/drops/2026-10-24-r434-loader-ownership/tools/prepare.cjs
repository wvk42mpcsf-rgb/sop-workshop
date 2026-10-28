// Author: Lead Dev's Codex. Generates an isolated proposal; never modifies the source mirror.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const code = path.resolve(root, '../..');
const branch = path.join(code, 'Branches/v39d-m1v3-neon');
const read = p => fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const hash = (a, s) => crypto.createHash(a).update(s).digest('hex');
const blob = s => hash('sha1', Buffer.concat([Buffer.from(`blob ${Buffer.byteLength(s)}\0`), Buffer.from(s)]));
const write = (p, s) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, s); };
const name = 'src/client/Vfx/M1Anim.luau';
const original = read(path.join(branch, name));
assert.equal(hash('sha256', original), '625ca5f8d2c54b95557f2940d01199e1b7776abbc7b4fdd899933c86d09ef4fe', 'exact R432 dae264d loader receipt');
const section = read(path.join(branch, 'v39d-m1v3-neon.diff')).split('diff --git ').find(x => x.startsWith(`a/${name} b/${name}\n`));
assert(section && blob(original).startsWith(section.match(/^index \w+\.\.(\w+)/m)[1]), 'source must match delivered dae264d postimage');
let source = original;
function replace(from, to) { assert.equal(source.split(from).length, 2, `unique anchor: ${from}`); source = source.replace(from, to); }
replace('local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })',
  'local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })\n-- R434 (Lead Dev\'s Codex): ownership is the Animator used by Play, not the track\'s Parent.\nlocal playingAnimator: { [Model]: Animator } = setmetatable({} :: any, { __mode = "k" })');
replace('local function track(animator: Animator, key: string, entry: Clip): AnimationTrack?',
  'local function ownsPlaying(model: Model): boolean\n\tlocal owner = playingAnimator[model]\n\treturn owner ~= nil and owner:IsDescendantOf(model) and animatorOf(model) == owner\nend\n\nlocal function track(animator: Animator, key: string, entry: Clip): AnimationTrack?');
replace('for model, current in playing do', 'for model in playing do');
replace('if not usable(model) or not current:IsDescendantOf(model) then', 'if not usable(model) or not ownsPlaying(model) then');
replace('local current = playing[model]\n\tif current then\n\t\tplaying[model] = nil',
  'local current = playing[model]\n\tplaying[model] = nil\n\tplayingAnimator[model] = nil\n\tif current then');
replace('if not (name and entry and loaded and loaded.Length > 0) then', 'if not (name and entry and animator and loaded and loaded.Length > 0) then');
replace('playing[model] = loaded\n\treturn true', 'playing[model] = loaded\n\tplayingAnimator[model] = animator\n\treturn true');
replace('local current = playing[model]\n\tif current and not current.IsPlaying then\n\t\tplaying[model] = nil\n\t\treturn false\n\tend\n\treturn current ~= nil',
  'local current = playing[model]\n\tif current and (not usable(model) or not ownsPlaying(model)) then\n\t\tM1Anim.stop(model)\n\t\treturn false\n\tend\n\tif not current or not current.IsPlaying then\n\t\tplaying[model] = nil\n\t\tplayingAnimator[model] = nil\n\t\treturn false\n\tend\n\treturn true');
write(path.join(root, 'reference', name), original);
write(path.join(root, 'proposal', name), source);
// A full-context unified hunk is deliberately simple and independently applicable.
const before = original.trimEnd().split('\n'), after = source.trimEnd().split('\n');
const patch = `diff --git a/${name} b/${name}\nindex ${blob(original)}..${blob(source)} 100644\n--- a/${name}\n+++ b/${name}\n@@ -1,${before.length} +1,${after.length} @@\n` + before.map(x => '-' + x).join('\n') + '\n' + after.map(x => '+' + x).join('\n') + '\n';
write(path.join(root, 'loader-ownership.diff'), patch);
const testPaths = ['tests/M1AnimOwnership.spec.luau', 'tests/runtime/harness/OwnerAckHarness.luau',
  'tests/runtime/run-owner-ack.luau', 'tests/runtime/owner-ack-harness.scenario.luau'];
const testPatch = testPaths.map(p => {
  const s = read(path.join(root, p)), lines = s.trimEnd().split('\n');
  return `diff --git a/${p} b/${p}\nnew file mode 100644\nindex 0000000000000000000000000000000000000000..${blob(s)}\n--- /dev/null\n+++ b/${p}\n@@ -0,0 +1,${lines.length} @@\n` + lines.map(x => '+' + x).join('\n') + '\n';
}).join('');
write(path.join(root, 'test-harness.diff'), testPatch);
const support = ['tests/runtime/harness/World.luau', 'tests/runtime/harness/Boot.luau', 'tests/runtime/run.luau'];
const manifest = read(path.join(code, 'Mirror/MANIFEST.txt'));
const supportReceipt = support.map(p => {
  const bytes = fs.readFileSync(path.join(code, 'Mirror', p));
  const expected = manifest.split('\n').find(x => x.endsWith('  ' + p))?.split('  ')[0];
  assert.equal(hash('sha256', bytes), expected, `master manifest: ${p}`);
  return { path: p, rawSha256: expected, base: 'master 5c8a078 (dae264d harness not separately delivered)' };
});
write(path.join(root, 'provenance.json'), JSON.stringify({ author: "Lead Dev's Codex", declaredHead: 'dae264dea939d4365d011c1946f3b698d95ed393', commitObjectVerified: false,
  source: { path: name, beforeSha256: hash('sha256', original), beforeBlob: blob(original), afterSha256: hash('sha256', source), afterBlob: blob(source) },
  supportReceipt, diffSha256: hash('sha256', patch), testDiffSha256: hash('sha256', testPatch),
  testPaths, luauExecuted: false, studioExecuted: false }, null, 2) + '\n');
console.log('Prepared one-file loader patch; delivered source blob and 3 master harness files verified.');
