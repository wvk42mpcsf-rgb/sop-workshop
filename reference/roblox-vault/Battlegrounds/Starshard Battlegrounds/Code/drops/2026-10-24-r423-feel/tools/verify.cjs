// Author: Lead Dev's Codex. Diff application/integrity checks, not Luau execution.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict'), crypto=require('node:crypto');
const root=path.resolve(__dirname,'..'),mirror=path.resolve(root,'../../Mirror');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const hash=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read(path.join(root,'verification.json')));
let checks=0;
function apply(text,diff,p) {
 const section=diff.split('diff --git ').find(s=>s.startsWith(`a/${p} b/${p}\n`));
 assert(section,'missing diff section');
 let lines=text.length?text.trimEnd().split('\n'):[];
 for(const h of section.split(/(?=^@@ )/m).slice(1)) {
  const body=h.slice(h.indexOf('\n')+1).trimEnd().split('\n');
  const old=body.filter(x=>x[0]!=='+'&&x[0]!=='\\').map(x=>x.slice(1));
  const next=body.filter(x=>x[0]!=='-'&&x[0]!=='\\').map(x=>x.slice(1));
  const matches=[];
  for(let i=0;i<=lines.length-old.length;i++) if(lines.slice(i,i+old.length).join('\n')===old.join('\n')) matches.push(i);
  assert.equal(matches.length,1,'hunk context must match exactly once');
  lines.splice(matches[0],old.length,...next);
 }
 return lines.join('\n')+'\n';
}
for(const f of receipt.files) {assert.equal(hash(fs.readFileSync(path.join(mirror,f.path))),f.sha256);checks++;}
const v39=read(path.resolve(root,'../../Branches/v39-m1-anim/v39-m1-anim.diff'));
for(const p of receipt.patches) {
 const diff=read(path.join(root,p.name+'.diff')); assert.equal(hash(diff),p.sha256);checks++;
 for(const f of p.files) {
  let before=fs.existsSync(path.join(mirror,f.path))?read(path.join(mirror,f.path)):'';
  if(p.name==='03-m1-interruption') before=apply(before,v39,f.path);
  assert.equal(hash(before),f.normalizedBase);
  assert.equal(apply(before,diff,f.path),read(path.join(root,p.name,f.path)));checks++;
 }
}
const fx='src/client/Controllers/CombatFx.luau';
let stack=apply(read(path.join(mirror,fx)),read(path.join(root,'01-recovery-buffer.diff')),fx);
stack=apply(stack,v39,fx);
stack=apply(stack,read(path.join(root,'03-m1-interruption.diff')),fx);
assert(stack.includes('function CombatFx.attackReadyAt()')&&stack.includes('M1Anim.stop(mine)'));checks++;
// A changed preimage must fail, instead of claiming an unrelated newer source was reviewed.
assert.throws(()=>apply(read(path.join(mirror,'src/client/Vfx/Feel.luau')).replace('saved[track] = track.Speed','saved[track] = 99'),read(path.join(root,'02-hitstop-tracks.diff')),'src/client/Vfx/Feel.luau'));checks++;
const result={checks,passed:true,luauExecuted:false,studioExecuted:false,scope:'manifest integrity, exact hunk application, snapshot equivalence, combined CombatFx stack, changed-preimage rejection'};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result));
