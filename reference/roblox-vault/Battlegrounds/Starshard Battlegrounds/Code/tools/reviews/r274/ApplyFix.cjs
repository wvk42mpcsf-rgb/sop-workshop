// Lead Dev's Codex, 2026-10-23. Review only. Copy a reviewed tree to NEW scratch, then verify/apply a text diff.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const lf=s=>s.replace(/\r\n/g,'\n');
const blob=s=>crypto.createHash('sha1').update(`blob ${Buffer.byteLength(s)}\0`).update(s).digest('hex');
function apply(base,dest,patch) {
  base=path.resolve(base);dest=path.resolve(dest);
  if(fs.existsSync(dest)||dest.startsWith(base+path.sep))throw Error('new independent scratch destination required');
  fs.cpSync(base,dest,{recursive:true});const raw=fs.readFileSync(patch),files=[];let hunks=0;
  for(const section of lf(raw.toString()).split(/^diff --git /m).slice(1)) {
    const lines=section.split('\n'),m=lines[0].match(/^a\/(.+) b\/(.+)$/),ix=section.match(/^index ([a-f0-9]+)\.\.([a-f0-9]+)/m);
    if(!m||m[1]!==m[2]||!ix||/^deleted file/m.test(section))throw Error('unsupported diff entry');
    const p=path.resolve(dest,m[2]);if(!p.startsWith(dest+path.sep))throw Error('unsafe path');
    let text=fs.existsSync(p)?lf(fs.readFileSync(p,'utf8')):'';
    if(/^0+$/.test(ix[1])) {if(fs.existsSync(p))throw Error('new-file collision');}
    else if(!blob(text).startsWith(ix[1]))throw Error('preimage '+m[2]);
    for(let i=1;i<lines.length;i++) {
      const h=lines[i].match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/);if(!h)continue;
      const old=[],next=[],a=+(h[2]??1),b=+(h[4]??1);let ac=0,bc=0;
      while(ac<a||bc<b){const l=lines[++i];if(l===undefined)throw Error('short hunk');if(l[0]==='\\')continue;
        if(l[0]===' '||l[0]==='-'){old.push(l.slice(1));ac++;}if(l[0]===' '||l[0]==='+'){next.push(l.slice(1));bc++;}}
      if(ac!==a||bc!==b)throw Error('hunk counts');
      const before=old.length?old.join('\n')+'\n':'',after=next.length?next.join('\n')+'\n':'';
      if(!before){if(text)throw Error('ambiguous insertion');text=after;}
      else {const pos=text.indexOf(before);if(pos<0||text.indexOf(before,pos+1)>=0)throw Error('context '+m[2]);text=text.slice(0,pos)+after+text.slice(pos+before.length);}
      hunks++;
    }
    if(!blob(text).startsWith(ix[2]))throw Error('postimage '+m[2]);
    fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,text);files.push(m[2]);
  }
  if(!files.length)throw Error('empty patch');
  return {patchSha256:crypto.createHash('sha256').update(raw).digest('hex'),entries:files.length,hunks,files};
}
module.exports={apply};
if(require.main===module)console.log(JSON.stringify(apply(...process.argv.slice(2)),null,2));
