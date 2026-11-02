// Author: Lead Dev's Codex. Generates only this isolated proposal; never edits delivered branch files.
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const root=path.resolve(__dirname,'..'),code=path.resolve(root,'../..');
const branch=path.join(code,'Branches/v39h-r442-instrumentation');
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
function write(p,s){p=path.join(root,p);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,s);}
function replaceOnce(s,a,b){if(s.split(a).length!==2)throw Error('nonunique anchor '+a);return s.replace(a,b);}
function smallDiff(p,old,next){
 const a=old.trimEnd().split('\n'),b=next.trimEnd().split('\n'),dp=Array.from({length:a.length+1},()=>new Uint16Array(b.length+1));
 for(let i=a.length-1;i>=0;i--)for(let j=b.length-1;j>=0;j--)dp[i][j]=a[i]===b[j]?1+dp[i+1][j+1]:Math.max(dp[i+1][j],dp[i][j+1]);
 const ops=[];let i=0,j=0;
 while(i<a.length||j<b.length){if(i<a.length&&j<b.length&&a[i]===b[j]){ops.push(' '+a[i++]);j++;}else if(j<b.length&&(i===a.length||dp[i][j+1]>dp[i+1][j]))ops.push('+'+b[j++]);else ops.push('-'+a[i++]);}
 const spans=[];for(let k=0;k<ops.length;k++)if(ops[k][0]!==' '){let lo=Math.max(0,k-3),hi=Math.min(ops.length,k+4);if(spans.length&&lo<=spans.at(-1)[1])spans.at(-1)[1]=hi;else spans.push([lo,hi]);}
 let out=`--- a/${p}\n+++ b/${p}\n`;
 for(const [lo,hi] of spans){let x=1,y=1;for(let k=0;k<lo;k++){if(ops[k][0]!=='+')x++;if(ops[k][0]!=='-')y++;}const part=ops.slice(lo,hi);out+=`@@ -${x},${part.filter(v=>v[0]!=='+').length} +${y},${part.filter(v=>v[0]!=='-').length} @@\n`+part.join('\n')+'\n';}return out;
}
const targets=['src/server/Test/DecoderProbe.luau','tests/r442/decoder.luau'];
const records=[];let diff='';
for(const p of targets){
 const raw=fs.readFileSync(path.join(branch,'src',p));let s=raw.toString();write('reference/'+p,raw);
 if(p.endsWith('DecoderProbe.luau')){
  s=replaceOnce(s,'local Probe = { enabled = enabled }','local Boundary = require(script.Parent.DecoderBoundary)\nlocal Probe = { enabled = enabled }');
  s=replaceOnce(s,'\tdecoder = callback','\t-- R453: private preboot opt-in; production and absent attribute preserve raw behavior.\n\tlocal guarded, summary = Boundary.wrap(callback, RunService:IsStudio() and RS:GetAttribute("R453DecodeGuardEnabled") == true)\n\tProbe.boundarySummary = summary\n\tdecoder = guarded');
  s=replaceOnce(s,'\t\tcallback(player, bytes, instances) -- raw gameplay behavior/errors unchanged for ordinary traffic','\t\tguarded(player, bytes, instances) -- same boundary for remote traffic and direct negative calls');
 }else{
  s=replaceOnce(s,'local results = { decoder = {}, encoder = {}, meta = {} }','local results = { decoder = {}, encoder = {}, meta = {} }\nresults.meta.r453Guard = process.args[2] == "on"');
  s=replaceOnce(s,'\tworld.game:FindFirstChild("ReplicatedStorage"):SetAttribute("R442DecoderEnabled", true)','\tworld.game:FindFirstChild("ReplicatedStorage"):SetAttribute("R442DecoderEnabled", true)\n\tworld.game:FindFirstChild("ReplicatedStorage"):SetAttribute("R453DecodeGuardEnabled", process.args[2] == "on")');
  s=replaceOnce(s,'\tresults.decoder = out','\tresults.decoder = out\n\tresults.meta.r453Boundary = x.probe.boundarySummary()');
 }
 write('proposal/'+p,s);records.push({path:p,reference:sha(raw),proposal:sha(s)});
 diff+=smallDiff(p,raw.toString(),s);
}
write('decoder-boundary.diff',diff);
write('provenance.json',JSON.stringify({author:"Lead Dev's Codex",base:'4f05cbf304e02dcd15bdbc1ca9b3902db2cff64f',enabledByDefault:false,scope:'disposable decoder seam only',files:records},null,2)+'\n');
console.log('Prepared two exact test-file edits; new boundary module retained.');
