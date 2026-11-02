// Lead Dev's Codex, 2026-10-23. Synthetic checker controls, never game evidence.
const assert=require('node:assert/strict'),G=require('./GraphicsAcceptance.cjs'),A=require('./Acceptance.cjs');
const base={'default.project.json':'{}','src/HeroLook.luau':'return {}'};
const tree={...base,'default.project.json':JSON.stringify({tree:{Lighting:{$properties:{LightingStyle:'Realistic',PrioritizeLightingQuality:true}}}})};
const rec=()=>({note:'Synthetic observation, not a runtime receipt.',artifacts:[{file:'synthetic',sha256:'a'.repeat(64)}]});
function fixture(){const e={commit:'a'.repeat(40),baseCommit:'1ce7c82c6e44e73d527c55ed4d0d40b2dd5cb357',runtimeAssetIds:[],approvedAssets:[],assetInventory:rec(),heroIds:Array.from({length:15},(_,i)=>'Hero'+i),heroLooks:[],lighting:{...rec(),rojoVersion:'7.7.1',serializedStyle:'Realistic',serializedPriority:true},pickerBackdrop:{...rec(),gradient:true,uploadedImages:0},palette:[],contrast:[],phoneFx:[],fxSourceReview:rec()};
  for(const id of e.heroIds)for(const rig of ['R6','R15'])e.heroLooks.push({...rec(),id,rig,complete:true,partCount:10,neonParts:1,classes:['Folder','Part','WeldConstraint']});
  const labels=['hp','surge','combo','skill1','skill2','skill3','skill4','shop','gear','ghost'];
  for(const mode of ['normal','low'])for(const size of [...A.SIZES,'1280x720']){
    e.palette.push({...rec(),mode,size,image:'synthetic',labels});
    for(const id of labels)e.contrast.push({id,mode,size,image:'synthetic',sampleNote:'Synthetic stroke and background samples.',pairs:Array.from({length:3},()=>({foreground:[0,0],button:[1,0],backdrop:[2,0]}))});
  }
  for(const mode of G.MODES)for(const cue of G.CUES)e.phoneFx.push({...rec(),mode,cue,tier:mode==='low'?'Low':'High',phone:true,duration:2,particlesEmitted:0,peakLiveParticles:0,peakNewParts:0,peakSlots:0,flashStartsPerRollingSecond:0,whiteFlashStarts:0,residualParts:0,residualSlots:0,baseline:{particlesEmitted:0,peakLiveParticles:0,peakNewParts:0},budgetOwner:'VfxBudget',sharedFlashCounter:true});return e;
}
const load=()=>({pixel:([x])=>x===0?[255,255,255]:[0,0,0]});
const inspect=(e,t=tree)=>G.inspect(e,base,t,load,()=>{});let n=0;
function test(name,f){f();n++;console.log('PASS',name);}
test('complete synthetic contract',()=>assert(inspect(fixture()).ok));
test('empty receipts rejected',()=>assert(!inspect({}).ok));
test('URL and bare numeric asset leads',()=>assert.deepEqual(G.assets({x:'rbxassetid://123456 https://www.roblox.com/asset/?id=777777 888888'}),['123456','777777','888888']));
test('unapproved new asset rejected',()=>assert(!inspect(fixture(),{...tree,x:'rbxassetid://123456'}).ok));
test('runtime computed asset rejected',()=>{const e=fixture();e.runtimeAssetIds=['123456'];assert(!inspect(e).ok);});
test('explicit approval allows new lead',()=>{const e=fixture();e.runtimeAssetIds=['123456'];e.approvedAssets=[{id:'123456',approvedBy:'Lead Dev',approvalRef:'Specific recorded approval reference',purpose:'approved test texture'}];assert(inspect(e).ok);});
test('mesh gear rejected',()=>{const e=fixture();e.heroLooks[0].classes.push('MeshPart');assert(!inspect(e).ok);});
test('missing hero rejected',()=>{const e=fixture();e.heroLooks.pop();assert(!inspect(e).ok);});
test('Neon 20 percent rejected',()=>{const e=fixture();e.heroLooks[0].neonParts=2;assert(!inspect(e).ok);});
// Use a real source filename to exercise the runtime-source scan.
test('aliased bracket lighting source rejected',()=>assert(!inspect(fixture(),{...tree,'src/a.luau':'l["LightingStyle"] = "Realistic"'}).ok));
test('missing project fields rejected',()=>assert(!inspect(fixture(),{...tree,'default.project.json':'{}'}).ok));
test('wrong Rojo receipt rejected',()=>{const e=fixture();e.lighting.rojoVersion='unknown';assert(!inspect(e).ok);});
test('uploaded picker rejected',()=>{const e=fixture();e.pickerBackdrop.uploadedImages=1;assert(!inspect(e).ok);});
test('missing palette sample rejected',()=>{const e=fixture();e.contrast.pop();assert(!inspect(e).ok);});
test('dark rendered text rejected',()=>assert(!G.inspect(fixture(),base,tree,()=>({pixel:()=>[20,20,20]}),()=>{}).ok));
test('phone part regression rejected',()=>{const e=fixture();e.phoneFx[0].peakNewParts=1;assert(!inspect(e).ok);});
test('flash over rolling cap rejected',()=>{const e=fixture();e.phoneFx[0].flashStartsPerRollingSecond=3;assert(!inspect(e).ok);});
test('reduced-effects flash rejected',()=>{const e=fixture();e.phoneFx.find(x=>x.mode==='reduced-effects').flashStartsPerRollingSecond=1;assert(!inspect(e).ok);});
test('RM white flash rejected',()=>{const e=fixture();e.phoneFx.find(x=>x.mode==='reduced-motion').whiteFlashStarts=1;assert(!inspect(e).ok);});
test('cleanup leak rejected',()=>{const e=fixture();e.phoneFx[0].residualSlots=1;assert(!inspect(e).ok);});
test('missing stress scenario rejected',()=>{const e=fixture();e.phoneFx.pop();assert(!inspect(e).ok);});
test('bypass owner rejected',()=>{const e=fixture();e.phoneFx[0].budgetOwner='new local pool';assert(!inspect(e).ok);});
test('Medium slot cap enforced',()=>{const e=fixture();e.phoneFx[0].tier='Medium';e.phoneFx[0].peakSlots=49;assert(!inspect(e).ok);});
test('Low slot cap enforced',()=>{const e=fixture();const r=e.phoneFx.find(x=>x.mode==='low');r.peakSlots=25;assert(!inspect(e).ok);});
console.log(`${n} synthetic graphics contract controls PASS; no game clearance.`);
