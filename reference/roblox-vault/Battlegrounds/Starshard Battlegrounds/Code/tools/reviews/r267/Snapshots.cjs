// Lead Dev's Codex, 2026-10-23. Read-only R269 artifact checks.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const [code,r2,prior]=process.argv.slice(2).map(p=>path.resolve(p));
const lf=s=>s.replace(/\r\n/g,'\n'),sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const branch=path.join(code,'Branches/ui-overhaul-r2');
for(const name of ['r264-fix-308f95d.diff','ui-overhaul-r2.diff'])console.log(name,sha(fs.readFileSync(path.join(branch,name))));
let snapshots=0;
for(const m of lf(fs.readFileSync(path.join(branch,'ui-overhaul-r2.diff'),'utf8')).matchAll(/^diff --git a\/(.*?) b\/(.*)$/gm)){
 const f=m[2];if(lf(fs.readFileSync(path.join(r2,f),'utf8'))!==lf(fs.readFileSync(path.join(branch,'files',f),'utf8')))throw Error('snapshot mismatch '+f);snapshots++;
}
console.log('MATCHED_R2_SNAPSHOTS',snapshots);
const differences=[];let same=0;
for(const line of fs.readFileSync(path.join(code,'Mirror/MANIFEST.txt'),'utf8').split(/\r?\n/)){
 const m=line.match(/^([a-f0-9]{64})\s+(.+)$/);if(!m)continue;
 let relative=m[2],p=path.join(code,'Mirror',relative),q=path.join(prior,relative);
 if(!fs.existsSync(p)){relative='dotfiles/'+relative.replace(/^\./,'');p=path.join(code,'Mirror',relative);q=path.join(prior,relative);}
 if(!fs.existsSync(q)||lf(fs.readFileSync(p,'utf8'))!==lf(fs.readFileSync(q,'utf8')))differences.push(relative);else same++;
}
console.log(JSON.stringify({allManifestContentCompared:same+differences.length,unchanged:same,metadataOrOtherDifferences:differences}));
