// Author: Lead Dev's Codex. Read-only integrity audit of delivered v40/v41 evidence.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const code=path.resolve(__dirname,'../../..');
const sha=(algorithm,b)=>crypto.createHash(algorithm).update(b).digest('hex');
const root=path.join(code,'Branches/v40-pose-joints');
let manifest=0;
for(const line of fs.readFileSync(path.join(root,'SHA256SUMS.txt'),'utf8').split(/\r?\n/)){
  const m=line.match(/^([a-f0-9]{64})\s+\*?(.+)$/); if(!m) continue;
  const file=path.resolve(root,m[2]); if(!file.startsWith(root+path.sep))throw Error('manifest escape');
  assert.equal(sha('sha256',fs.readFileSync(file)),m[1],m[2]);manifest++;
}
const v41=path.join(code,'Branches/v41-hero-looks-v2');
const diff=fs.readFileSync(path.join(v41,'v41-hero-looks-v2-e83b9f1..8068cf7.diff'),'utf8').replace(/\r\n/g,'\n');
let blobs=0;
for(const part of diff.split('diff --git ').slice(1)){
  const rel=part.match(/^a\/(.*?) b\//)?.[1],expected=part.match(/\nindex [a-f0-9]+\.\.([a-f0-9]+)/)?.[1];
  assert(rel && expected,'diff identity');
  const file=path.resolve(v41,rel);assert(file.startsWith(v41+path.sep),'path bounds');
  const bytes=Buffer.from(fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n'));
  const hash=sha('sha1',Buffer.concat([Buffer.from(`blob ${bytes.length}\0`),bytes]));
  assert(hash.startsWith(expected),rel);blobs++;
}
assert.equal(blobs,15);
const report={result:'PASS',v40ManifestFiles:manifest,v41FinalGitBlobs:blobs,visualSamplesViewed:4,studioRunByThisReviewer:false,phoneFps:'NOT DELIVERED',v3AvatarDrop:'NOT DELIVERED'};
fs.writeFileSync(path.resolve(__dirname,'../receipt-audit.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report));
