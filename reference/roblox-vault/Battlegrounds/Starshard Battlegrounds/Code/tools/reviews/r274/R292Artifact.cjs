// Lead Dev's Codex, 2026-10-23. Read-only embedded-source delta inventory, not runtime acceptance.
// node R292Artifact.cjs <previous-place-evidence.json> <new-place-evidence.json> <reviewed-Shop-root>
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
const normal = value => value.replaceAll('\r\n', '\n');
function review(oldFile, newFile, shopRoot) {
  const old = JSON.parse(fs.readFileSync(oldFile, 'utf8'));
  const current = JSON.parse(fs.readFileSync(newFile, 'utf8'));
  const index = records => {
    const result = new Map();
    for (const item of records) {
      if (result.has(item.path)) throw Error('duplicate embedded path: ' + item.path);
      result.set(item.path, item.source);
    }
    return result;
  };
  const before = index(old.scripts), after = index(current.scripts);
  const changes = [...new Set([...before.keys(), ...after.keys()])].sort()
    .filter(p => normal(before.get(p) || '') !== normal(after.get(p) || ''))
    .map(p => ({path:p, before:before.has(p)?hash(before.get(p)):null, after:after.has(p)?hash(after.get(p)):null}));
  const shop = [
    ['StarterPlayer/StarterPlayerScripts/Client/UI/Shop', 'src/client/UI/Shop.luau'],
    ['ReplicatedStorage/Shared/Logic/HudLayout', 'src/shared/Logic/HudLayout.luau'],
  ].map(([embedded, file]) => {
    if (!after.has(embedded)) throw Error('missing embedded script: ' + embedded);
    const source = fs.readFileSync(path.join(shopRoot,file),'utf8');
    return {file, exactNormalizedMatch:normal(source)===normal(after.get(embedded)), embeddedSha256:hash(after.get(embedded))};
  });
  return {scope:'Embedded bytes only; no Git ancestry, original project/tests, rendered or runtime proof.',
    previousPlaceSha256:old.placeSha256, placeSha256:current.placeSha256,
    embeddedScripts:after.size, changes, shop,
    lightingXml:current.lightingXml,
    sourceInventory:[...after].sort(([a],[b])=>a.localeCompare(b)).map(([p,s])=>({path:p,sha256:hash(s)}))};
}
module.exports = {review};
if(require.main===module) {
  try { console.log(JSON.stringify(review(...process.argv.slice(2)),null,2)); }
  catch(error) { console.error(error.message); process.exitCode=2; }
}
