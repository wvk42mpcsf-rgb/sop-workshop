// Author: Lead Dev's Codex. Produces a ONE-LINE TEMP trial proposal, never changes input Config.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
function trial(source) {
  const before='HitStopResume = { Enabled = false }';
  if (source.split(before).length!==2) throw Error('need exactly one OFF HitStopResume field');
  return source.replace(before,'HitStopResume = { Enabled = true }');
}
module.exports={trial};
if(require.main===module){
  const bytes=fs.readFileSync(process.argv[2]);
  const sha=x=>crypto.createHash('sha256').update(x).digest('hex');
  if(sha(bytes)!==process.argv[3]) throw Error('Config exact SHA required');
  const source=bytes.toString('utf8').replace(/\r\n/g,'\n'),out=trial(source);
  const lines=source.split('\n'),i=lines.findIndex(x=>x.includes('HitStopResume = { Enabled = false }'));
  const diff=`--- a/src/shared/Config.luau\n+++ b/src/shared/Config.luau\n@@ -${i+1} +${i+1} @@\n-${lines[i]}\n+${out.split('\n')[i]}\n`;
  fs.writeFileSync(path.resolve(__dirname,'../private-r444-trial.diff'),diff);
  fs.writeFileSync(path.resolve(__dirname,'../private-r444-trial.json'),JSON.stringify({inputSha256:sha(bytes),outputSha256:sha(out),changedFields:['Feel.HitStopResume.Enabled'],scope:'TEMP LOCAL TRIAL ONLY',shippingCleared:false,runtime:'NOT RUN'},null,2)+'\n');
}
