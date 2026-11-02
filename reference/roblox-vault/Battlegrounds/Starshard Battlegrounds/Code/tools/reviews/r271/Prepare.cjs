// Lead Dev's Codex, 2026-10-23. Review only: verify delivered artifacts and create new scratch trees.
const fs = require('node:fs'), path = require('node:path'), crypto = require('node:crypto');
const [code, destination, combinedPrior] = process.argv.slice(2).map(p => path.resolve(p));
if (fs.existsSync(destination)) throw Error('destination must be new');
const lf = s => s.replace(/\r\n/g, '\n');
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const blob = s => crypto.createHash('sha1').update(`blob ${Buffer.byteLength(s)}\0`).update(s).digest('hex');
const mirror = path.join(code, 'Mirror');
const manifest = fs.readFileSync(path.join(mirror, 'MANIFEST.txt'), 'utf8');
if (!manifest.startsWith('Mirror manifest at master f5797445b6ff0d4e20ad09323cfdcf5ff46d4441')) throw Error('wrong base');
let verified = 0;
for (const l of manifest.split(/\r?\n/)) {
  const m = l.match(/^([a-f0-9]{64})\s+(.+)$/); if (!m) continue;
  let p = path.join(mirror, m[2]);
  if (!fs.existsSync(p)) p = path.join(mirror, 'dotfiles', m[2].replace(/^\./, ''));
  if (sha(fs.readFileSync(p)) !== m[1]) throw Error('manifest ' + m[2]);
  verified++;
}
const raw = fs.readFileSync(path.join(code, 'Branches/roster-homage-r1/roster-homage-r1.diff'));
if (sha(raw) !== '0ca972313711a8e45c032e9f4a281236614d4fd52338a4460a10eff157c9c2e6') throw Error('patch SHA');
function normalize(d) {
  for (const e of fs.readdirSync(d, {withFileTypes:true})) {
    const p = path.join(d,e.name);
    if(e.isDirectory()) normalize(p);
    else if(/\.(luau|lua|json|toml|md|py|blink|txt)$/.test(e.name)) fs.writeFileSync(p,lf(fs.readFileSync(p,'utf8')));
  }
}
function apply(root) {
  let entries=0, hunks=0;
  for (const section of lf(raw.toString()).split(/^diff --git /m).slice(1)) {
    const lines=section.split('\n'), file=lines[0].match(/^a\/(.*?) b\/(.*)$/)[2];
    const target=path.join(root,file), ix=section.match(/^index ([a-f0-9]+)\.\.([a-f0-9]+)/m);
    let text=fs.existsSync(target)?lf(fs.readFileSync(target,'utf8')):'';
    if(ix[1]==='0000000') {if(fs.existsSync(target))throw Error('collision '+file);}
    else if(!blob(text).startsWith(ix[1]))throw Error('preimage '+file);
    for(let i=1;i<lines.length;i++) {
      const h=lines[i].match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/); if(!h)continue;
      const a=+(h[2]??1),b=+(h[4]??1),old=[],next=[];let ac=0,bc=0;
      while(ac<a||bc<b){const l=lines[++i];if(l===undefined)throw Error('short hunk');if(l[0]==='\\')continue;
        if(l[0]===' '||l[0]==='-'){old.push(l.slice(1));ac++;}if(l[0]===' '||l[0]==='+'){next.push(l.slice(1));bc++;}}
      if(ac!==a||bc!==b)throw Error('counts');
      const before=old.length?old.join('\n')+'\n':'',after=next.length?next.join('\n')+'\n':'';
      if(!before){if(text)throw Error('empty insertion');text=after;}
      else {const pos=text.indexOf(before);if(pos<0||text.indexOf(before,pos+1)>=0)throw Error('context '+file);text=text.slice(0,pos)+after+text.slice(pos+before.length);}
      hunks++;
    }
    if(!blob(text).startsWith(ix[2]))throw Error('postimage '+file);
    if(text!==lf(fs.readFileSync(path.join(code,'Branches/roster-homage-r1/files',file),'utf8')))throw Error('snapshot '+file);
    fs.mkdirSync(path.dirname(target),{recursive:true});fs.writeFileSync(target,text);entries++;
  }
  return {entries,hunks};
}
fs.mkdirSync(destination,{recursive:true});
const standalone=path.join(destination,'roster'),combined=path.join(destination,'combined');
fs.cpSync(mirror,standalone,{recursive:true});normalize(standalone);
fs.cpSync(combinedPrior,combined,{recursive:true});normalize(combined);
console.log(JSON.stringify({verifiedManifest:verified,patchSha:sha(raw),standalone:apply(standalone),combined:apply(combined)},null,2));
