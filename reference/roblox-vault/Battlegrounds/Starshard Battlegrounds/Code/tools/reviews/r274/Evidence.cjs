// Lead Dev's Codex, 2026-10-23. Read-only comparisons and delivered capture/build identity.
const fs = require('node:fs'), path = require('node:path'), crypto = require('node:crypto');
const [root, prior, shots, build] = process.argv.slice(2);
const hash = b => crypto.createHash('sha256').update(b).digest('hex');
const lf = s => s.replace(/\r\n/g, '\n');
const changed=[];
function walk(dir, rel='') {
  for(const e of fs.readdirSync(dir,{withFileTypes:true})) {
    const name=path.join(rel,e.name), now=path.join(dir,e.name), before=path.join(prior,name);
    if(e.isDirectory())walk(now,name);
    else if(!fs.existsSync(before)||lf(fs.readFileSync(now,'utf8'))!==lf(fs.readFileSync(before,'utf8')))changed.push(name);
  }
}
for(const dir of ['src','tests','net'])walk(path.join(root,dir),dir);
const index=fs.readFileSync(path.join(shots,'index.md'),'utf8');let images=0;
for(const line of index.split(/\r?\n/)) {
  const m=line.match(/!\[\[([^\]]+\.png)\]\].*`([a-f0-9]{64})`/);if(!m)continue;
  if(hash(fs.readFileSync(path.join(shots,m[1])))!==m[2])throw Error('capture hash '+m[1]);images++;
}
const result={changedSinceR271Combined:changed,verifiedImages:images};
if(build)result.buildSha=hash(fs.readFileSync(build));
console.log(JSON.stringify(result,null,2));
