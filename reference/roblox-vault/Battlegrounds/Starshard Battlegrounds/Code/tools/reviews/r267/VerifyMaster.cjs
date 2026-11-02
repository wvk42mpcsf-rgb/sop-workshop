// Lead Dev's Codex, 2026-10-23. Read-only comparison; scratch copy only after checks pass.
// node VerifyMaster.cjs <Code root> <previously verified movement-final> <new scratch dir>
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const [code, prior, scratch] = process.argv.slice(2).map(p => path.resolve(p));
if (!code || !prior || !scratch) throw Error('three paths required');
if (fs.existsSync(scratch)) throw Error('scratch must be new');
const mirror = path.join(code, 'Mirror');
const lf = s => s.replace(/\r\n/g, '\n');
const manifest = fs.readFileSync(path.join(mirror, 'MANIFEST.txt'), 'utf8');
if (!manifest.startsWith('Mirror manifest at master f5797445b6ff0d4e20ad09323cfdcf5ff46d4441')) throw Error('unexpected master');
let exact = 0, transport = 0;
for (const line of manifest.split(/\r?\n/)) {
  const m = line.match(/^([a-f0-9]{64})\s+(.+)$/);
  if (!m) continue;
  let p = path.join(mirror, m[2]);
  if (!fs.existsSync(p)) {
    p = path.join(mirror, 'dotfiles', m[2].replace(/^\./, ''));
    transport++;
  } else exact++;
  if (crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex') !== m[1]) throw Error('manifest mismatch ' + m[2]);
}
function files(root, sub) {
  const found = [];
  function walk(d) {
    for (const e of fs.readdirSync(path.join(root, d), {withFileTypes: true})) {
      const f = path.join(d, e.name);
      if (e.isDirectory()) walk(f); else found.push(f);
    }
  }
  walk(sub);
  return found;
}
const counts = {}, differences = [], extras = [];
for (const dir of ['src', 'tests', 'net']) {
  const names = files(mirror, dir);
  counts[dir] = names.length;
  for (const f of names) {
    const p = path.join(prior, f);
    if (!fs.existsSync(p) || lf(fs.readFileSync(path.join(mirror, f), 'utf8')) !== lf(fs.readFileSync(p, 'utf8'))) differences.push(f);
  }
  for (const f of files(prior, dir)) {
    if (!names.includes(f) && !/^review-r\d+\.luau$/.test(path.basename(f))) extras.push(f);
  }
}
const evidence = {master: manifest.split(/\r?\n/)[0], manifestExact: exact, manifestTransport: transport, counts, differences, extras};
console.log(JSON.stringify(evidence, null, 2));
if (differences.length || extras.length) throw Error('source/test/network equivalence failed');
fs.cpSync(mirror, scratch, {recursive: true});
// Audit sources are Git-LF-sensitive. Normalize only the disposable copy.
function normalize(d) {
  for (const e of fs.readdirSync(d, {withFileTypes: true})) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) normalize(p);
    else if (/\.(luau|lua|json|toml|md|py|blink|txt)$/.test(e.name)) fs.writeFileSync(p, lf(fs.readFileSync(p, 'utf8')));
  }
}
normalize(scratch);
fs.writeFileSync(path.join(scratch, 'review-r267-identity.json'), JSON.stringify(evidence, null, 2));
