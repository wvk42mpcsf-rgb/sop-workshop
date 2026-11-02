// Author: Lead Dev's Codex. Independent exact patch application + integrity/static contracts; NOT Luau execution.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'), read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/\r\n/g,'\n');
const sha=x=>crypto.createHash('sha256').update(x).digest('hex');
const p=JSON.parse(read('provenance.json')), checks=[];
function check(name,fn){fn();checks.push(name);}
function apply(a,section){const header=section.match(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@\n/m);assert(header);const lines=section.slice(section.indexOf(header[0])+header[0].length).trimEnd().split('\n');const old=lines.filter(x=>x[0]==='-').map(x=>x.slice(1));const next=lines.filter(x=>x[0]==='+').map(x=>x.slice(1));assert.equal(old.length,+header[2]);assert.equal(next.length,+header[4]);assert.equal(old.length?old.join('\n')+'\n':'',a);return next.join('\n')+'\n';}
const sections=read('two-client-kit.diff').split('diff --git ').slice(1);assert.equal(sections.length,5);
for(const s of sections){const file=s.match(/^a\/(.+) b\/\1\n/)[1],r=p.files[file],a=r.newFile?'':read('reference/'+file),b=read('proposal/'+file);
 check(file+' frozen preimage',()=>{if(!r.newFile)assert.equal(sha(a),r.preimageSha256);});
 check(file+' independently applied',()=>assert.equal(apply(a,s),b));
 check(file+' postimage hash',()=>assert.equal(sha(b),r.postimageSha256));
 check(file+' rejects altered preimage',()=>assert.throws(()=>apply(a+'--changed\n',s)));
}
for(const [f,h] of Object.entries(p.support)) check(f+' unchanged reference',()=>assert.equal(sha(read('reference/'+f)),h));
const fx=read('proposal/src/client/Controllers/CombatFx.luau'), server=read('proposal/src/server/Services/CombatService.luau'),
 probe=read('proposal/src/client/Test/OwnerAckProbe.luau'), transport=read('proposal/src/client/Test/CallbackTransport.luau'),decoder=read('proposal/src/server/Test/DecoderProbe.luau');
check('one shared presenter remains',()=>assert.equal((fx.match(/local function presentMove\(/g)||[]).length,1));
check('actual callbacks wrapped, one per route',()=>{for(const route of ['MoveFx','MoveResult'])assert.equal((fx.match(new RegExp('Net\\.'+route+'\\.On\\(Probe\\.wrap','g'))||[]).length,1);});
check('gate requires Studio preboot and OwnerAck',()=>assert(probe.includes('RunService:IsStudio() and RS:GetAttribute("R442Enabled") == true and Config.OwnerAck.Enabled')));
check('disabled wrap returns original callback',()=>assert(probe.includes('if enabled then adapter.wrap(route, callback) else callback')));
check('default config off',()=>assert(/OwnerAck\s*=\s*{\s*Enabled\s*=\s*false/.test(read('reference/src/shared/Config.luau'))));
check('no config or protocol changes',()=>assert(!p.files['src/shared/Config.luau']&&!p.files['net/game.blink']));
check('no transport network sends',()=>assert(!/\.Fire|:Fire|RemoteEvent/.test(transport)));
check('owner-only MoveFx loss',()=>assert(transport.includes('route == "MoveFx" and not owner(data) then "pass"')));
check('bounded holds and history',()=>assert(transport.includes('#held < 128')&&transport.includes('#history > 128')));
check('dequeue precedes release callback',()=>assert(transport.indexOf('table.remove(held, index)')<transport.indexOf('item.callback(table.clone(item.data))')));
check('synthetic injection explicit',()=>assert(transport.includes('synthetic:unknown')&&transport.includes('synthetic:duplicate')));
check('state comes from actual ledger/predictor',()=>assert(fx.includes('tickets = count, order = #ownerLedger.order')&&fx.includes('deadline = if p then p.deadline else 0')));
check('real expiry and decision traced',()=>assert(fx.includes('Probe.record("expire"')&&fx.includes('decision = decision.kind')));
check('retains existing M1 lifecycle and owner stream guard',()=>assert(fx.includes('M1Anim.start()')&&fx.includes('M1Anim.stop(model)')&&fx.includes('Config.OwnerAck.Enabled and data.Fighter == player.Character')));
check('server probe observes before limiter but changes no branch',()=>assert(server.includes('DecoderProbe.handler()\n\t\tlocal fighter = intentFighter(player)')));
check('decoder invokes captured actual closure',()=>assert(decoder.includes('decoder = callback')&&decoder.includes('pcall(decoder, sample.player, bytes, instances)')));
check('decoder requires isolated verified frame',()=>assert(decoder.includes('assert(verifiedSingleUseMove')));
check('malformed exceptions are failures, not passes',()=>assert(decoder.includes('local pass = ok and actions == 0')));
check('decoder positive controls bookend negatives',()=>assert(decoder.includes('valid-duplicate-positive-control')&&decoder.includes('post-malformed-valid-recovery')));
check('raw decoder type negatives present',()=>{for(const name of ['truncated-','wrong-buffer-type','nil-buffer','wrong-instance-table-type','missing-instance-side-channel'])assert(decoder.includes(name));});
check('nine adapter cases prepared',()=>assert.equal((read('tests/CallbackTransport.spec.luau').match(/cases\[/g)||[]).length,9));
check('trace allowlist excludes identifiers',()=>assert(!/\b(?:UserId|Name)\s*=/.test(probe)));
const result={base:p.base,status:'pass',checks:checks.length,details:checks,unitCasesPrepared:9,unitCasesExecuted:0,studio:'not_run',luauStrict:'not_run',decoder:'not_run-generated-endpoint-required'};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result));
