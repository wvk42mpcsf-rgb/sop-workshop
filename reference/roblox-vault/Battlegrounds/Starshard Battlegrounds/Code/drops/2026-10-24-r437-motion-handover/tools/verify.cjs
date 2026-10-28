// Author: Lead Dev's Codex. Independent exact diff application and source checks; no Luau execution.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..');const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
const checks=[];function check(name,fn){fn();checks.push(name);}
const receipt=JSON.parse(read('provenance.json'));
const patch=read('motion-handover.diff');
function apply(before,section){
 const lines=section.split('\n');const h=lines.findIndex(s=>s.startsWith('@@ '));
 const m=/^@@ -1,(\d+) \+1,(\d+) @@$/.exec(lines[h]);assert(m,'invalid hunk');
 const removed=[],added=[];
 for(const line of lines.slice(h+1)){
  if(!line)continue;
  assert(line[0]==='-'||line[0]==='+','invalid diff payload');
  (line[0]==='-'?removed:added).push(line.slice(1));
 }
 assert.equal(removed.length,Number(m[1]));assert.equal(added.length,Number(m[2]));
 assert.equal(removed.join('\n')+'\n',before,'preimage differs');return added.join('\n')+'\n';
}
for(const [file,entry] of Object.entries(receipt.files)){
 const before=read('reference/'+file),after=read('proposal/'+file);
 const section=patch.split('diff --git ').find(s=>s.startsWith('a/'+file+' b/'+file+'\n'));
 check(file+' frozen preimage hash',()=>assert.equal(sha(before),entry.preimageSha256));
 check(file+' proposal hash',()=>assert.equal(sha(after),entry.postimageSha256));
 check(file+' independent patch application',()=>assert.equal(apply(before,section),after));
 check(file+' changed preimage rejection',()=>assert.throws(()=>apply(before+'-- drift\n',section)));
 check(file+' malformed hunk rejection',()=>assert.throws(()=>apply(before,section.replace('@@ -1,','@@ -2,'))));
}
const motion=read('proposal/src/client/Controllers/Motion.luau'),config=read('proposal/src/shared/Config.luau');
check('default flag OFF',()=>assert(config.includes('MotionHandover = { Enabled = false }')));
check('stop drive before Knockback path',()=>assert(/Net\.Knockback\.On\(function\(data\)\n\t\tif handoverEnabled\(\) then\n\t\t\tstopDrive\(\)/.test(motion)));
check('replacement stops before creating new constraint',()=>assert(motion.indexOf('stopDrive()\n\tend\n\tlocal attachment')>0));
check('interruption skips release cap',()=>assert(motion.includes('if capOnEnd and not interrupted then')));
check('only current owned completion clears active slot',()=>assert(motion.includes('if activeStop == finish then')));
check('callback cleanup retained',()=>assert(motion.includes('byDistance:Disconnect()')));
check('obsolete death guard',()=>assert(motion.includes('if player.Character ~= character then\n\t\t\t\t\t\treturn')));
check('existing distance wall and knockback rules retained',()=>{
 for(const text of ['DashCap.pushSpeed','DashCap.wallSpeed','DashCap.BLOCKED_FRAMES','root.AssemblyLinearVelocity = data.Velocity','MovementFeel.adopt(predictions','MovementFeel.expire(predictions'])assert(motion.includes(text),text);
});
const tests=read('tests/MotionHandover.spec.luau');
check('seven actual-controller controls prepared',()=>{
 assert.equal((tests.match(/^cases\[/gm)||[]).length,7);
 assert(tests.includes('luau.compile(fs.readFile("src/client/Controllers/Motion.luau"))'));
});
const result={checks:checks.length,passed:checks,base:receipt.base,luau:'UNRUN',studio:'UNRUN',
 testCasesPrepared:7,productPatchSha256:sha(patch),testSha256:sha(tests)};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(`${checks.length} integrity/application/static checks PASS; seven Luau cases UNRUN`);
