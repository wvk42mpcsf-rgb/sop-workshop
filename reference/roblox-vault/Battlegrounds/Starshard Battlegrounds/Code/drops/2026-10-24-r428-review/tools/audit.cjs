// Author: Lead Dev's Codex. Read-only source binding; does not execute Luau or change game source.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const mirror = path.resolve(root, '../../Mirror');
const manifest = fs.readFileSync(path.join(mirror, 'MANIFEST.txt'), 'utf8');
const sha = bytes => crypto.createHash('sha256').update(bytes).digest('hex');
assert(manifest.includes('master 5c8a07877468c53251211f2553d3f3a2988aa442'));
const entries = new Map([...manifest.matchAll(/^([a-f0-9]{64})  (.+)\r?$/gm)].map(m => [m[2].trimEnd(), m[1]]));
const paths = ['net/game.blink', 'src/shared/Logic/PredictLogic.luau', 'src/shared/Logic/MoveLookup.luau',
  'src/client/Controllers/CombatFx.luau', 'src/client/Controllers/Input.luau',
  'src/server/Services/CombatService.luau', 'src/server/Combat/Fighter.luau',
  'src/shared/Config.luau', 'tests/Predict.spec.luau'];
const sources = paths.map(file => {
  const bytes = fs.readFileSync(path.join(mirror, file));
  assert.equal(sha(bytes), entries.get(file), `Manifest mismatch: ${file}`);
  const lines = bytes.toString('utf8').split(/\r?\n/);
  return { path: file, sha256: sha(bytes), references: lines.flatMap((line, i) =>
    /event (UseMove|MoveFx)|Type: (Unreliable|Reliable)|s\.pending = nil|p\.moveId == moveId|FloorMaterial|table\.find\(fighter\.Statuses, "Hover"\)|function PredictLogic\.(serverMove|expire)|GetNetworkPing/.test(line)
      ? [{ line: i + 1, text: line.trim() }] : []) };
});
const branchRoot = path.resolve(root, '../../Branches/v39-m1-anim');
const branchText = fs.readFileSync(path.join(branchRoot, 'BRANCH.md'), 'utf8');
assert(/^head: b07dbde\r?$/m.test(branchText), 'Delivery changed: review current source before continuing');
const branch = ['BRANCH.md', 'v39-m1-anim.diff'].map(file => ({ path: file,
  sha256: sha(fs.readFileSync(path.join(branchRoot, file))) }));
const result = { master: '5c8a07877468c53251211f2553d3f3a2988aa442', verifiedMasterFiles: sources.length,
  sources, deliveredBranchHead: 'b07dbde', branch, liveD225c06Verified: false,
  luauExecuted: false, studioExecuted: false, scope: 'Raw-byte manifest binding and source line inventory only' };
fs.writeFileSync(path.join(root, 'source-audit.json'), JSON.stringify(result, null, 2) + '\n');
console.log(JSON.stringify({ verifiedMasterFiles: sources.length, deliveredBranchHead: result.deliveredBranchHead,
  luauExecuted: false, studioExecuted: false }));
