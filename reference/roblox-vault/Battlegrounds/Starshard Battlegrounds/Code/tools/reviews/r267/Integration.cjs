// Lead Dev's Codex, 2026-10-23. Review-only exact-context composition in a NEW scratch tree.
// node Integration.cjs <Code root> <new scratch dir> <r2 reconstructed dir>
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const [code,dst,r2]=process.argv.slice(2).map(p=>path.resolve(p));
if(fs.existsSync(dst))throw Error('new scratch required');
const lf=s=>s.replace(/\r\n/g,'\n');
fs.cpSync(path.join(code,'Mirror'),dst,{recursive:true});
const branches=['ui-overhaul-r1/ui-overhaul-r1.diff','ui-overhaul-r2/ui-overhaul-r2.diff'];
let entries=0,hunks=0;const overlaps=[];
for(const name of branches){
 const raw=fs.readFileSync(path.join(code,'Branches',name));
 console.log(name,'SHA256',crypto.createHash('sha256').update(raw).digest('hex'));
 for(const section of lf(raw.toString()).split(/^diff --git /m).slice(1)){
  const lines=section.split('\n'),file=lines[0].match(/^a\/(.*?) b\/(.*)$/)[2],target=path.join(dst,file);
  const exists=fs.existsSync(target),index=section.match(/^index ([0-9a-f]+)\.\.([0-9a-f]+)/m);
  if(index[1]==='0000000'&&exists)throw Error('new file collision '+file);
  let text=exists?lf(fs.readFileSync(target,'utf8')):'';
  for(let i=1;i<lines.length;i++){
   const h=lines[i].match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/);if(!h)continue;
   const a=+(h[2]??1),b=+(h[4]??1),old=[],next=[];let ac=0,bc=0;
   while(ac<a||bc<b){const l=lines[++i];if(l===undefined)throw Error('short hunk');if(l[0]==='\\')continue;
    if(l[0]===' '||l[0]==='-'){old.push(l.slice(1));ac++;}if(l[0]===' '||l[0]==='+'){next.push(l.slice(1));bc++;}
   }
   if(ac!==a||bc!==b)throw Error('hunk count');
   const before=old.length?old.join('\n')+'\n':'',after=next.length?next.join('\n')+'\n':'';
   if(!before){if(text)throw Error('empty context insertion '+file);text=after;}
   else {const first=text.indexOf(before);if(first<0||text.indexOf(before,first+1)>=0)throw Error('missing/ambiguous exact context '+file);text=text.slice(0,first)+after+text.slice(first+before.length);}
   hunks++;
  }
  fs.mkdirSync(path.dirname(target),{recursive:true});fs.writeFileSync(target,text);entries++;
  if(name.startsWith('ui-overhaul-r2')){
   if(text!==lf(fs.readFileSync(path.join(r2,file),'utf8')))overlaps.push(file);
  }
 }
}
// Normalize the scratch only, for CRLF-sensitive source audits.
function walk(d){for(const e of fs.readdirSync(d,{withFileTypes:true})){const p=path.join(d,e.name);if(e.isDirectory())walk(p);else if(/\.(luau|lua|json|toml|md|py|blink|txt)$/.test(e.name))fs.writeFileSync(p,lf(fs.readFileSync(p,'utf8')));}}walk(dst);
console.log(JSON.stringify({entries,hunks,filesRetainingMovementDifferences:overlaps}));
